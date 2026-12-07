#!/bin/sh
# Runs every test against the stand-in Noita API. Needs LuaJIT.
# Every .lua file directly in tests/ is a test; what they share is in tests/support/.
# Usage (from the mod folder): sh tests/run_tests.sh
cd "$(dirname "$0")/.." || exit 1
failed=0
for t in tests/*.lua; do
	out=$(luajit "$t" 2>&1)
	if [ $? -eq 0 ]; then
		echo "pass  $t"
	else
		echo "FAIL  $t"
		echo "$out" | grep -E "FAIL|error|attempt" | head -3 | sed 's/^/      /'
		failed=1
	fi
done
exit $failed
