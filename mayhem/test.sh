#!/usr/bin/env bash
# mayhem/test.sh — RUN upstream's Catch2 unit tests for the readers the harnesses fuzz (built by
# mayhem/build.sh in build-tests/, normal flags). They assert parsed values (known-answer tests),
# so a neutered library fails them. Emits a CTRF report.
set -uo pipefail
[ -n "${SOURCE_DATE_EPOCH:-}" ] || unset SOURCE_DATE_EPOCH
: "${MAYHEM_JOBS:=$(nproc)}"
cd "$SRC"

emit_ctrf() {
  local tool="$1" passed="$2" failed="$3" skipped="${4:-0}" pending="${5:-0}" other="${6:-0}"
  local tests=$(( passed + failed + skipped + pending + other ))
  cat > "${CTRF_REPORT:-$SRC/ctrf-report.json}" <<JSON
{
  "results": {
    "tool": { "name": "$tool" },
    "summary": {
      "tests": $tests,
      "passed": $passed,
      "failed": $failed,
      "pending": $pending,
      "skipped": $skipped,
      "other": $other
    }
  }
}
JSON
  printf 'CTRF {"results":{"tool":{"name":"%s"},"summary":{"tests":%d,"passed":%d,"failed":%d,"pending":%d,"skipped":%d,"other":%d}}}\n' \
    "$tool" "$tests" "$passed" "$failed" "$pending" "$skipped" "$other"
  [ "$failed" -eq 0 ]
}

TESTS=(testStorage testSTOFileAdapter testTRCFileAdapter testMarkerData testDataTable testFunctions testSerialization)
passed=0; failed=0
for t in "${TESTS[@]}"; do
  if [ ! -x "build-tests/$t" ]; then
    echo "missing build-tests/$t (mayhem/build.sh should have built it)" >&2
    failed=$((failed + 1)); continue
  fi
done
[ "$failed" -eq 0 ] || { emit_ctrf cmake-ctest 0 "$failed"; exit 1; }

regex="^($(IFS='|'; echo "${TESTS[*]}"))\$"
# -V keeps each test's own output (prefixed "<n>: "): ctest only sees exit codes, so a test counts
# as passed only when ctest says Passed AND Catch2 itself printed its all-passed summary ("All tests passed" / "test cases: N | N passed").
out=$(cd build-tests && ctest -V -R "$regex" 2>&1)
echo "$out"
for t in "${TESTS[@]}"; do
  n=$(grep -Eo "Test +#[0-9]+: $t " <<<"$out" | head -1 | grep -Eo "[0-9]+")
  if [ -n "$n" ] && grep -Eq "Test +#$n: $t \.+ +Passed" <<<"$out" \
     && grep -Eq "^$n: (All tests passed|test cases: +([1-9][0-9]*) \| +\2 passed\s*$)" <<<"$out"; then
    passed=$((passed + 1))
  else
    failed=$((failed + 1))
  fi
done
emit_ctrf cmake-ctest "$passed" "$failed"
