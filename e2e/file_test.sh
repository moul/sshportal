#!/usr/bin/env bash
# Build-only cross check: prints file(1) and size, matches a pattern.
# Usage: file_test.sh <bin> <pattern>. Needs file on PATH: --test_env=PATH.
set -euo pipefail
desc="$(file -L "$1")"
echo "file: $desc"
echo "size: $(wc -c <"$1") bytes"
case "$desc" in
*"$2"*) ;;
*) echo "FAIL: expected $2" >&2; exit 1 ;;
esac
