#!/usr/bin/env bash
# The gate: import once, then every test part side by side. Exit 0 means good.
# Usage: ./verify.sh [part ...]   (default: all parts)
set -uo pipefail
cd "$(dirname "$0")"
GODOT="${GODOT:-$(command -v godot || echo /Applications/Godot.app/Contents/MacOS/Godot)}"
parts=("$@"); [ $# -eq 0 ] && parts=(story bargains bargains2 systems interface hunter missions pressure chases)
logs="$(mktemp -d)"; trap 'rm -rf "$logs"' EXIT
"$GODOT" --headless --path . --import >"$logs/import" 2>&1
fail=0; pids=()
SECONDS=0
for p in "${parts[@]}"; do
  "$GODOT" --headless --path . --fixed-fps 60 res://tests/test_runner.tscn -- --part="$p" >"$logs/$p" 2>&1 &
  pids+=($!)
done
for i in "${!parts[@]}"; do
  wait "${pids[$i]}" || fail=1
  log="$logs/${parts[$i]}"
  cat "$log"; echo "(${SECONDS}s)"
  grep -q "^RESULT" "$log" || { echo "${parts[$i]}: did not finish"; fail=1; }
  grep -q "SCRIPT ERROR\|Parse Error" "$log" && { echo "${parts[$i]}: script errors above"; fail=1; }
done
[ $fail -eq 0 ] && echo "ALL CHECKS PASSED"
exit $fail
