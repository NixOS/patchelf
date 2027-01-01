#! /bin/sh -e

if test "$(uname -m)" != x86_64 || test "$(uname)" != Linux; then
    exit 77
fi

SCRATCH="scratch/$(basename "$0" .sh)"
READELF=${READELF:-readelf}

rm -rf "${SCRATCH}"
mkdir -p "${SCRATCH}"
cp main-no-pie "${SCRATCH}/crafted"

# Build a valid ELF64-LE layout whose header LOAD has a large virtual base
# and whose first reserved section starts 4 GiB above it. Growing the header
# would take more than 2^32 pages, which used to wrap when stored in an
# unsigned int and pass the underrun check.
read_le() { # file decoffset width
    od -An -t u1 -j "$2" -N "$3" "$1" \
        | awk '{v=0; for (i=NF; i>=1; i--) v=v*256+$i; print v}'
}
poke_le() { # file decoffset width value
    i=0
    while test "$i" -lt "$3"; do
        byte=$(( ($4 >> (8 * i)) & 255 ))
        printf '%b' "\\$(printf '%03o' "$byte")" \
            | dd of="$1" bs=1 seek="$(( $2 + i ))" count=1 conv=notrunc status=none
        i=$((i + 1))
    done
}

file="${SCRATCH}/crafted"
e_phoff=$(read_le "$file" 32 8)
e_phentsize=$(read_le "$file" 54 2)
e_phnum=$(read_le "$file" 56 2)
e_shoff=$(read_le "$file" 40 8)
e_shentsize=$(read_le "$file" 58 2)

header_load=
i=0
while test "$i" -lt "$e_phnum"; do
    off=$((e_phoff + i * e_phentsize))
    if test "$(read_le "$file" "$off" 4)" -eq 1 &&
        test "$(read_le "$file" "$((off + 8))" 8)" -eq 0; then
        header_load=$i
        break
    fi
    i=$((i + 1))
done
test -n "${header_load}"

sh_info=$("${READELF}" -SW "$file" | awk '
    /\.gnu\.version[[:space:]]/ {
        line = $0
        sub(/^[[:space:]]*\[[[:space:]]*/, "", line)
        idx = line
        sub(/\].*/, "", idx)
        sub(/^[^]]*\][[:space:]]+/, "", line)
        split(line, field, /[[:space:]]+/)
        print idx, field[4]
        exit
    }')
sh_index=${sh_info%% *}
sh_offset_hex=${sh_info#* }
test -n "${sh_index}"
test -n "${sh_offset_hex}"
test "${sh_index}" != "${sh_offset_hex}"
start_offset=$((0x${sh_offset_hex}))

page_size=4096
first_page=4294967296
truncated_pages=1048560
reserved_page=$((first_page + start_offset - start_offset % page_size))
first_reserved=$((first_page + start_offset))
header_base=$(((4294967296 + truncated_pages) * page_size + reserved_page))

# Make the header LOAD reusable by ending it before the reserved sections.
load_off=$((e_phoff + header_load * e_phentsize))
poke_le "$file" "$((load_off + 16))" 8 "$header_base"
poke_le "$file" "$((load_off + 24))" 8 "$header_base"
poke_le "$file" "$((load_off + 32))" 8 "$start_offset"
poke_le "$file" "$((load_off + 40))" 8 "$start_offset"

# Raise the first reserved section to the 4 GiB page-aligned base.
poke_le "$file" "$((e_shoff + sh_index * e_shentsize + 16))" 8 "$first_reserved"

if ASAN_OPTIONS="${ASAN_OPTIONS:+${ASAN_OPTIONS}:}max_allocation_size_mb=512" \
    ../src/patchelf --set-rpath /aaaaaaaa \
        --output "${SCRATCH}/out" "$file" \
        > "${SCRATCH}/stdout" 2> "${SCRATCH}/stderr"; then
    echo "patchelf unexpectedly accepted the crafted ELF"
    exit 1
fi

grep -q "virtual address space underrun!" "${SCRATCH}/stderr"
