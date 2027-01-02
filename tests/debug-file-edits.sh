#! /bin/sh -e

SCRATCH=scratch/$(basename "$0" .sh)

rm -rf "${SCRATCH}"
mkdir -p "${SCRATCH}"

# Debug-only ELF files have SHT_NOBITS dynamic and string sections. Operations
# that need their contents should leave the file alone instead of failing.
for args in \
    "--add-needed libz.so" \
    "--set-soname libnew.so" \
    "--no-default-lib" \
    "--add-debug-tag" \
    "--remove-needed libc.so.6" \
    "--replace-needed libc.so.6 libc2.so"
do
    cp libbig-dynstr.debug "${SCRATCH}/target"
    # shellcheck disable=SC2086
    ../src/patchelf $args "${SCRATCH}/target"
    cmp libbig-dynstr.debug "${SCRATCH}/target"
done
