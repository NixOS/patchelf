#! /bin/sh -e
# Regression: splitting a PT_LOAD in shiftFile() builds the new program header
# from the split segment's fields. They must be read with rdi() first; using
# the raw fields on a foreign-endian ELF gives a garbage offset and address.

SCRATCH=scratch/$(basename "$0" .sh)
READELF=${READELF:-readelf}
PATCHELF=../src/patchelf

rm -rf "${SCRATCH}"
mkdir -p "${SCRATCH}"

# A long rpath grows the headers past the first LOAD and splits it.
rpath=
i=0
while [ "$i" -lt 60 ]; do
    rpath="${rpath}../"
    i=$((i + 1))
done
rpath="${rpath}lib"

for arch in s390 powerpc; do
    cp "${srcdir:?}/no-rpath-prebuild/no-rpath-${arch}" "${SCRATCH}/no-rpath-${arch}"
    "${PATCHELF}" --page-size 4096 --output "${SCRATCH}/out-${arch}" \
        --set-rpath "$rpath" "${SCRATCH}/no-rpath-${arch}"

    if ! "${READELF}" -lW "${SCRATCH}/out-${arch}" > "${SCRATCH}/phdrs-${arch}" 2> "${SCRATCH}/err-${arch}"; then
        cat "${SCRATCH}/err-${arch}" >&2
        exit 1
    fi
    if [ -s "${SCRATCH}/err-${arch}" ]; then
        cat "${SCRATCH}/err-${arch}" >&2
        exit 1
    fi
    if ! grep -Eq '^  LOAD +0x0+ ' "${SCRATCH}/phdrs-${arch}"; then
        echo "missing PT_LOAD at offset 0 for ${arch}" >&2
        cat "${SCRATCH}/phdrs-${arch}" >&2
        exit 1
    fi
done
