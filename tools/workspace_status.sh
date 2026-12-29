#!/usr/bin/env bash
# Bazel workspace status, used only by --config=release (see .bazelrc).
# Same values as the Makefile: git describe --tags --always, short sha.
echo "STABLE_GIT_TAG $(git describe --tags --always)"
echo "STABLE_GIT_SHA $(git rev-parse --short HEAD)"
