#!/usr/bin/env bash
# Checks the --version output of a sshportal binary.
# Usage: version_test.sh <bin> stamped|unstamped
set -euo pipefail
bin="$1"
mode="$2"

ver="$("$bin" --version)"
echo "version: $ver"
case "$mode" in
unstamped)
	[[ "$ver" == *" version n/a (n/a)" ]] || { echo "FAIL: expected n/a (n/a) without --stamp" >&2; exit 1; }
	;;
stamped)
	# Tag from git describe --tags --always, short sha from git rev-parse.
	[[ "$ver" =~ \ version\ ([^ ]+)\ \(([0-9a-f]{7,40})\)$ ]] || { echo "FAIL: no tag (sha) in stamped build" >&2; exit 1; }
	[[ "${BASH_REMATCH[1]}" != "n/a" ]] || { echo "FAIL: tag is n/a" >&2; exit 1; }
	;;
*)
	echo "usage: $0 <bin> stamped|unstamped" >&2
	exit 2
	;;
esac
echo "OK"
