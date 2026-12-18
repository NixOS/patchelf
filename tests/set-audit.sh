#! /bin/sh -e
SCRATCH=scratch/$(basename "$0" .sh)
READELF=${READELF:-readelf}

rm -rf "${SCRATCH}"
mkdir -p "${SCRATCH}"

cp simple simple-pie "${SCRATCH}/"

for prog in simple simple-pie; do
    ../src/patchelf --set-audit /nonexistent/libaudit.so "${SCRATCH}/${prog}"
    ../src/patchelf --set-audit /nonexistent/libaudit.so "${SCRATCH}/${prog}"
    ../src/patchelf --set-audit libother.so "${SCRATCH}/${prog}"

    dynamic=$(${READELF} -d "${SCRATCH}/${prog}")
    echo "$dynamic"
    if test "$(echo "$dynamic" | grep -c '(AUDIT)')" != 1; then
        echo "failed --set-audit test. Expected one DT_AUDIT entry"
        exit 1
    fi
    if ! echo "$dynamic" | grep '(AUDIT)' | grep -q '\[libother.so\]'; then
        echo "failed --set-audit test. Expected DT_AUDIT to be libother.so"
        exit 1
    fi

    # The loader ignores audit modules it can't find.
    output=$("${SCRATCH}/${prog}" 2>/dev/null)
    if test "$output" != "Hello World"; then
        echo "failed --set-audit test. Program output: $output"
        exit 1
    fi
done
