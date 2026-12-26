#!/bin/bash
# Runs every suite of tests/, a few at a time. Usage: packaging/tests.sh <godot>
set -uo pipefail
godot=$1
cd "$(dirname "$0")/.."
export godot logs=$(mktemp -d)
one() {
	local n
	n=$(basename "$1" .gd)
	if timeout 300 "$godot" --headless --path . -s "res://$1" > "$logs/$n.txt" 2>&1 && ! grep -q 'SCRIPT ERROR' "$logs/$n.txt"; then
		echo "ok    $n"
	else
		echo "FAILED $n"; tail -20 "$logs/$n.txt"; return 1
	fi
}
export -f one
ls tests/*_test.gd | xargs -P "$(nproc)" -I{} bash -c 'one {}'
