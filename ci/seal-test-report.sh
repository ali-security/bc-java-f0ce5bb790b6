#!/bin/sh
# Seal CI: print the per-module JUnit totals and every skipped test with its reason, read from
# <module>/build/test-results/**/TEST-*.xml, as the last output of the Travis job.
# Usage: sh ci/seal-test-report.sh core prov ...
echo "=================== SEAL TEST RESULTS ==================="
grep -h '^TEST SUMMARY \[' "$HOME/seal-gradle.log" 2>/dev/null || echo "No Gradle TEST SUMMARY lines"
for m in "$@"; do
  d="$m/build/test-results"
  if [ ! -d "$d" ]; then
    echo "JUNIT XML SUMMARY [:$m]: no test-results directory"
    continue
  fi
  find "$d" -name 'TEST-*.xml' | xargs -r awk -v mod="$m" '
    /<testsuite / {
      n++
      if (match($0, / tests="[0-9]+"/))    t += substr($0, RSTART + 8, RLENGTH - 9)
      if (match($0, / failures="[0-9]+"/)) f += substr($0, RSTART + 11, RLENGTH - 12)
      if (match($0, / errors="[0-9]+"/))   e += substr($0, RSTART + 9, RLENGTH - 10)
      if (match($0, / skipped="[0-9]+"/))  s += substr($0, RSTART + 10, RLENGTH - 11)
    }
    /<testcase / { tc = $0; sub(/.*<testcase /, "", tc); sub(/>.*$/, "", tc) }
    /<skipped/ { r = $0; sub(/^[ \t]*/, "", r); skips[++k] = "SKIPPED [" mod "] " tc " :: " r }
    END {
      printf "JUNIT XML SUMMARY [:%s]: %d suites, %d tests, %d passed, %d failed, %d skipped\n", mod, n, t, t - f - e - s, f + e, s
      for (i = 1; i <= k; i++) print skips[i]
    }'
done
