#!/usr/bin/env bash
set -euo pipefail

LDCONFIG_BIN="$(command -v ldconfig || true)"
if [[ -z "$LDCONFIG_BIN" && -x /usr/sbin/ldconfig ]]; then
  LDCONFIG_BIN="/usr/sbin/ldconfig"
elif [[ -z "$LDCONFIG_BIN" && -x /sbin/ldconfig ]]; then
  LDCONFIG_BIN="/sbin/ldconfig"
fi

if [[ -z "$LDCONFIG_BIN" ]]; then
  echo "ERROR: ldconfig not found (this check requires Linux)." >&2
  exit 1
fi

if ! command -v ldd >/dev/null 2>&1; then
  echo "ERROR: ldd not found (this check requires Linux)." >&2
  exit 1
fi

ldconfig_path="$("$LDCONFIG_BIN" -p | awk '/libc\.so\.6/ {print $NF; exit}')"
ldd_path="$(ldd /bin/ls | awk '/libc\.so\.6/ {print $3; exit}')"

echo "ldconfig -p libc.so.6 path: $ldconfig_path"
echo "ldd /bin/ls libc.so.6 path: $ldd_path"

if [[ -z "$ldconfig_path" || -z "$ldd_path" ]]; then
  echo "FAIL: could not extract libc.so.6 path" >&2
  exit 1
fi

if [[ "$ldconfig_path" != "$ldd_path" ]]; then
  echo "FAIL: libc.so.6 paths differ" >&2
  exit 1
fi

echo "PASS: ldconfig -p and ldd /bin/ls resolve libc.so.6 to the same path."
