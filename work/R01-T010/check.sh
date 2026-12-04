#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
FIXTURE="$SCRIPT_DIR/fixture.txt"

if [[ ! -f "$FIXTURE" ]]; then
  echo "Missing fixture: $FIXTURE" >&2
  exit 1
fi

tmpdir="$(mktemp -d)"
trap 'rm -rf "$tmpdir"' EXIT

awk_out="$tmpdir/awk.out"
grep_out="$tmpdir/grep.out"
sed_out="$tmpdir/sed.out"
plain_grep_out="$tmpdir/plain_grep.out"

awk '$1 ~ /^Linux/' "$FIXTURE" > "$awk_out"
grep -E '^[[:space:]]*Linux' "$FIXTURE" > "$grep_out"
sed -n '/^[[:space:]]*Linux/p' "$FIXTURE" > "$sed_out"
grep '^Linux' "$FIXTURE" > "$plain_grep_out" || true

diff -u "$awk_out" "$grep_out"
diff -u "$awk_out" "$sed_out"

if diff -u "$awk_out" "$plain_grep_out" >/dev/null 2>&1; then
  echo "Expected plain grep '^Linux' to differ from awk on indented fixture lines" >&2
  exit 1
fi

echo "PASS: awk, fixed grep, and sed outputs match on $FIXTURE (and plain grep '^Linux' differs as expected)."
