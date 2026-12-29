#! /bin/sh -e
# Regression test: an executable must not grow below the lowest address that
# can be mapped.
#
# rewriteSectionsExecutable() makes room with pages in front of the first
# segment. Linux maps nothing below vm.mmap_min_addr, so an executable that
# started there no longer did after that, while patchelf reported success. Go's
# linker starts executables at 0x10000 on every architecture but x86. See
# https://github.com/NixOS/patchelf/issues/404 (ARM) and
# https://github.com/NixOS/patchelf/issues/622 (riscv64).

PATCHELF=${PATCHELF:-../src/patchelf}
READELF=${READELF:-readelf}
CC=${CC:-cc}

SCRATCH=scratch/$(basename "$0" .sh)
rm -rf "${SCRATCH}"
mkdir -p "${SCRATCH}"

# vm.mmap_min_addr is 64 KiB on many systems, and at most 32 KiB on ARM.
case $(${CC} -dumpmachine) in
    arm*) start=0x8000 ;;
    *) start=0x10000 ;;
esac

first_load_addr() {
    ${READELF} -lW "$1" | awk '$1 == "LOAD" { print $3; exit }'
}

runs() {
    exitCode=0
    "$1" || exitCode=$?
    test "$exitCode" -eq 46
}

check() {
    addr=$(first_load_addr "${SCRATCH}/$1")
    if test "$((addr))" -ne "$((start))"; then
        echo "FAIL: $1: the first segment moved from $start to $addr"
        exit 1
    fi
    if ! runs "${SCRATCH}/$1"; then
        echo "FAIL: $1: the patched executable does not run"
        exit 1
    fi
}

echo 'int main(void) { return 46; }' > "${SCRATCH}/low.c"
# With an rpath, a longer one only moves .dynstr. Without one, .dynamic has to
# move as well, and into a writable segment.
for name in rpath no-rpath; do
    rpath=
    if test "$name" = rpath; then
        rpath=-Wl,-rpath,/nonexistent
    fi
    # shellcheck disable=SC2086
    if ! ${CC} -fno-pie -no-pie "-Wl,-Ttext-segment=$start" $rpath \
            "${SCRATCH}/low.c" -o "${SCRATCH}/$name" 2>/dev/null ||
        test "$(($(first_load_addr "${SCRATCH}/$name")))" -ne "$((start))"
    then
        echo "SKIP: the linker cannot place an executable at $start"
        exit 77
    fi
    if ! runs "${SCRATCH}/$name"; then
        echo "SKIP: an executable at $start does not run here"
        exit 77
    fi

    # More than the first page has left, then more than the new segment has.
    for size in 800 9000; do
        ${PATCHELF} --set-rpath "$(printf "%0${size}d" 0)" "${SCRATCH}/$name"
        check "$name"
    done
done
