#!/usr/bin/env bash
# Checks a static musl sshportal binary, then runs it: --version, then a
# real server on a sqlite db (exercises cgo go-sqlite3) probed by the
# binary's own healthcheck. Usage: static_test.sh <bin> <arch-pattern> [runner]
# Needs file (and qemu-aarch64 for arm64) on PATH: pass --test_env=PATH.
set -euo pipefail
bin="$1"
arch="$2"
runner="${3:-}"
run() { if [ -n "$runner" ]; then "$runner" "$bin" "$@"; else "$bin" "$@"; fi; }

desc="$(file -L "$bin")"
echo "file: $desc"
echo "size: $(wc -c <"$bin") bytes"
case "$desc" in
*"$arch"*"statically linked"*) ;;
*) echo "FAIL: not a static $arch ELF" >&2; exit 1 ;;
esac

ver="$(run --version)"
echo "version: $ver"
case "$ver" in
*"version"*) ;;
*) echo "FAIL: unexpected --version output" >&2; exit 1 ;;
esac

tmp="${TEST_TMPDIR:-$(mktemp -d)}"
port=$((20000 + RANDOM % 20000))
run server --bind-address "127.0.0.1:$port" --db-conn "$tmp/sshportal.db" \
	--logs-location "$tmp/log" >"$tmp/server.log" 2>&1 &
pid=$!
trap 'kill "$pid" 2>/dev/null || true' EXIT
if ! timeout 60 "${runner:-env}" "$bin" healthcheck --addr "127.0.0.1:$port" --wait --quiet; then
	echo "FAIL: healthcheck" >&2
	cat "$tmp/server.log" >&2
	exit 1
fi
echo "healthcheck: OK"
test -s "$tmp/sshportal.db" || { echo "FAIL: no sqlite db" >&2; exit 1; }
echo "sqlite db: $(wc -c <"$tmp/sshportal.db") bytes"
