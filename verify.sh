#!/usr/bin/env bash
# The gate: import once, then the test parts, a few at a time. Exit 0 means good.
# Usage: ./verify.sh [part ...]   (default: all parts)   JOBS=2 ./verify.sh to go easier
set -uo pipefail
cd "$(dirname "$0")"
export GODOT="${GODOT:-$(command -v godot || echo /Applications/Godot.app/Contents/MacOS/Godot)}"
# Longest first, so no slow part is left running alone at the end.
parts=("$@"); [ $# -eq 0 ] && parts=(bargains2 bargains chases missions pressure story systems hunter interface)
export logs="$(mktemp -d)"; trap 'rm -rf "$logs"' EXIT
"$GODOT" --headless --path . --import >"$logs/import" 2>&1
# Four at once: each part is a whole city, and more than that swaps on 8 GB.
printf '%s\n' "${parts[@]}" | xargs -P "${JOBS:-4}" -I{} bash -c '
  SECONDS=0
  "$GODOT" --headless --path . --fixed-fps 60 res://tests/test_runner.tscn -- --part={} >"$logs/{}" 2>&1
  echo "$? ${SECONDS}s" >"$logs/{}.status"'
fail=0
for p in "${parts[@]}"; do
  log="$logs/$p"; read -r code took <"$log.status"
  cat "$log"; echo "($p: $took)"
  [ "$code" = 0 ] || fail=1
  grep -q "^RESULT" "$log" || { echo "$p: did not finish"; fail=1; }
  grep -q "SCRIPT ERROR\|Parse Error" "$log" && { echo "$p: script errors above"; fail=1; }
done
[ $fail -eq 0 ] && echo "ALL CHECKS PASSED"
exit $fail
