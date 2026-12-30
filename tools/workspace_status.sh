#!/usr/bin/env bash
# Bazel workspace status, used only by --config=release (see .bazelrc).
# Same values as the Makefile, but with a fixed hash length: the default one
# depends on how many objects the clone has, and would change the bytes.
echo "STABLE_GIT_TAG $(git describe --tags --always --abbrev=12)"
echo "STABLE_GIT_SHA $(git rev-parse --short=12 HEAD)"
