#! /bin/sh -e

if test "$(uname -m)" != x86_64 || test "$(uname)" != Linux; then
    exit 77
fi

SCRATCH=scratch/$(basename "$0" .sh)
READELF=${READELF:-readelf}

rm -rf "${SCRATCH}"
mkdir -p "${SCRATCH}"
cp dynamic-symbol "${SCRATCH}/"

../src/patchelf --set-rpath /tmp/lib "${SCRATCH}/dynamic-symbol"

dynamic=$(${READELF} -SW "${SCRATCH}/dynamic-symbol" |
    sed -n 's/.* \.dynamic  *DYNAMIC  *\([0-9a-f]*\).*/\1/p')
symbol=$(${READELF} -sW "${SCRATCH}/dynamic-symbol" |
    awk '$NF == "_DYNAMIC" { print $2; exit }')
test -n "$dynamic"
test "$((0x$dynamic))" -eq "$((0x$symbol))"

"${SCRATCH}/dynamic-symbol" > "${SCRATCH}/dynamic.out"
grep -q '^1d ' "${SCRATCH}/dynamic.out"
