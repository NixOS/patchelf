#! /bin/sh -e
# Regression test for https://github.com/NixOS/patchelf/issues/683
#
# Fixture: mips32-rld-map-rel-pie.gz, a stripped ELF32 little-endian MIPS
# PIE with a .rld_map section and a DT_MIPS_RLD_MAP_REL dynamic entry.
# Rebuild it with zig (python-zig, pip package ziglang):
#
#   printf 'void __start(void){for(;;);}\n' > x.c
#   python-zig cc -target mipsel-linux-musl -nostdlib -fPIE -pie \
#       -Wl,-e,__start -Wl,-s -o mips32-rld-map-rel-pie x.c
#   gzip -9 -c mips32-rld-map-rel-pie > mips32-rld-map-rel-pie.gz
#
# --add-needed grows .dynamic and .dynstr enough that .dynamic is relocated
# past .rld_map, so rld_map_addr - entry_addr is negative. The offset is
# stored modulo the ELF address width (2^32 for this ELF32 fixture); patchelf
# used to compute it at host width, and the checked 32-bit write threw
# "value truncation".
#
# The check is the loader's invariant
#   entry_addr + d_val == .rld_map_addr   (mod 2^32)
# computed from readelf output, so it runs on any host without a MIPS
# machine or executing the binary. The test also asserts that the
# DT_MIPS_RLD_MAP_REL entry really sits past .rld_map; without that the
# invariant would hold for a small positive offset too and the negative
# wraparound branch would not be exercised.

PATCHELF=$(readlink -f "../src/patchelf")
SCRATCH="scratch/$(basename "$0" .sh)"
READELF=${READELF:-readelf}
EXEC_NAME="mips32-rld-map-rel-pie"

if ! command -v gzip >/dev/null; then
    echo "skipping test: gzip not found"
    exit 77
fi

rm -rf "${SCRATCH}"
mkdir -p "${SCRATCH}"

gzip -c -d "${srcdir:?}/${EXEC_NAME}.gz" > "${SCRATCH}/${EXEC_NAME}"
cd "${SCRATCH}"

${PATCHELF} --add-needed libm.so.6 "${EXEC_NAME}"

# One readelf pass. awk emits the .dynamic address, the slot index of the
# DT_MIPS_RLD_MAP_REL entry, the dynamic entsize, the .rld_map address and
# the stored d_val; the -S index "[ N]"/"[NN]" is stripped first so the
# section name is always $1. Section fields get a 0x prefix for shell
# arithmetic; d_val is passed through as readelf prints it.
read -r dyn_addr slot ent rld_addr d_val <<EOF
$(${READELF} -SWd "${EXEC_NAME}" | sed 's/^ *\[[ 0-9]*\]//' | awk '
    $1 == ".dynamic"   { dyn = $3; ent = $6 }
    $1 == ".rld_map"   { rld = $3 }
    /^ 0x/             { i++ }
    /MIPS_RLD_MAP_REL/ { slot = i-1; val = $NF }
    END { printf "0x%s %d 0x%s 0x%s %s\n", dyn, slot, ent, rld, val }')
EOF

if [ -z "${dyn_addr:-}" ] || [ -z "${rld_addr:-}" ] || [ -z "${d_val:-}" ]; then
    echo "${EXEC_NAME}: could not parse .dynamic/.rld_map/DT_MIPS_RLD_MAP_REL from readelf output"
    exit 1
fi

entry_addr=$(( dyn_addr + slot * ent ))
rld_num=$(( rld_addr ))

# The bug needs a negative offset: the dynamic entry must sit past .rld_map.
if [ "$entry_addr" -le "$rld_num" ]; then
    echo "${EXEC_NAME}: DT_MIPS_RLD_MAP_REL entry 0x$(printf '%x\n' "$entry_addr") does not follow .rld_map 0x$(printf '%x' "$rld_num"); the negative offset is not exercised"
    exit 1
fi

# The stored offset wraps modulo 2^32 when .dynamic lands past .rld_map.
off=$(( entry_addr + d_val - rld_num ))
mod=$(( (off % 4294967296 + 4294967296) % 4294967296 ))
if [ "$mod" -ne 0 ]; then
    echo "${EXEC_NAME}: DT_MIPS_RLD_MAP_REL misses .rld_map by $mod bytes (mod 2^32)"
    exit 1
fi
