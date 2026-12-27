#!/usr/bin/env bash
set -uo pipefail
cd "$(dirname "$0")"
GODOT="${GODOT:-$HOME/.local/bin/godot}"
LOG=/tmp/check.log
: > "$LOG"
fail=0

"$GODOT" --headless --path game --import >>"$LOG" 2>&1 || fail=1
timeout 120 "$GODOT" --headless --path game --script res://tests/run_tests.gd >>"$LOG" 2>&1 || fail=1
grep -qE "SCRIPT ERROR|Parse Error" "$LOG" && fail=1

if [ -d server/tests ]; then
  (cd server && timeout 120 python3 -m pytest -q) >>"$LOG" 2>&1 || fail=1
fi

tail -n 40 "$LOG"
if [ "$fail" -eq 0 ]; then echo "CHECK: PASS"; else echo "CHECK: FAIL (log: $LOG)"; fi
exit "$fail"
