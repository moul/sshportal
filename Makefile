GOPKG ?= moul.io/sshportal
GOBINS ?= .
DOCKER_IMAGE ?= moul/sshportal

VERSION ?= `git describe --tags --always`
VCS_REF ?= `git rev-parse --short HEAD`
GO_INSTALL_OPTS = -ldflags="-X main.GitSha=$(VCS_REF) -X main.GitTag=$(VERSION)"
PORT ?= 2222
# One module. rules.mk would otherwise search go.mod files through the
# bazel-* symlinks and run go inside Bazel's Go SDK.
GOMOD_DIRS ?= .

include rules.mk

DB_VERSION ?=	v$(shell grep -E 'ID: "[0-9]+",' pkg/bastion/dbinit.go | tail -n 1 | cut -d'"' -f2)
AES_KEY ?=	my-dummy-aes-key

BAZEL ?= bazelisk
# The release binaries: host, cross with real cgo SQLite, static musl.
BAZEL_TARGETS ?= //:sshportal //e2e:sshportal_linux_arm64 //e2e:sshportal_macos_arm64 \
	//e2e:sshportal_windows_amd64 //e2e:sshportal_linux_amd64_musl //e2e:sshportal_linux_arm64_musl
# Manual tests: need file and qemu-aarch64 on PATH.
BAZEL_E2E ?= //e2e:host_file_test //e2e:linux_arm64_file_test //e2e:macos_arm64_file_test \
	//e2e:windows_amd64_file_test //e2e:amd64_musl_test //e2e:qemu_arm64_test

# Fails when go.mod is not tidy, gazelle would change a BUILD file, MODULE.bazel
# or its lock file is stale, or Bazel would link other Go module versions than
# go.mod names (go_deps.config(checks = "error") in MODULE.bazel).
.PHONY: bazel-check
bazel-check:
	$(GO) mod tidy -diff
	$(BAZEL) run //:gazelle -- -mode=diff
	@tmp=$$(mktemp -d) && cp MODULE.bazel MODULE.bazel.lock $$tmp/ && \
	  $(BAZEL) mod tidy && \
	  diff -u $$tmp/MODULE.bazel MODULE.bazel && diff -u $$tmp/MODULE.bazel.lock MODULE.bazel.lock
	$(BAZEL) build --nobuild --lockfile_mode=error --check_direct_dependencies=error //...

.PHONY: bazel-test
bazel-test:
	$(BAZEL) test --test_env=PATH //... $(BAZEL_E2E)
	$(BAZEL) build --config=release $(BAZEL_TARGETS)

.PHONY: integration
integration:
	cd ./examples/integration && make

.PHONY: _docker_install
_docker_install:
	CGO_ENABLED=1 $(GO) build -ldflags '-extldflags "-static" $(LDFLAGS)' -tags netgo -v -o /go/bin/sshportal

.PHONY: dev
dev:
	-$(GO) get github.com/githubnemo/CompileDaemon
	CompileDaemon -exclude-dir=.git -exclude=".#*" -color=true -command="./sshportal server --debug --bind-address=:$(PORT) --aes-key=$(AES_KEY) $(EXTRA_RUN_OPTS)" .

.PHONY: backup
backup:
	mkdir -p data/backups
	cp sshportal.db data/backups/$(shell date +%s)-$(DB_VERSION)-sshportal.sqlite

doc:
	dot -Tsvg ./.assets/overview.dot > ./.assets/overview.svg
	dot -Tsvg ./.assets/cluster-mysql.dot > ./.assets/cluster-mysql.svg
	dot -Tsvg ./.assets/flow-diagram.dot > ./.assets/flow-diagram.svg
	dot -Tpng ./.assets/overview.dot > ./.assets/overview.png
	dot -Tpng ./.assets/cluster-mysql.dot > ./.assets/cluster-mysql.png
	dot -Tpng ./.assets/flow-diagram.dot > ./.assets/flow-diagram.png

.PHONY: goreleaser
goreleaser:
	GORELEASER_GITHUB_TOKEN=$(GORELEASER_GITHUB_TOKEN) GITHUB_TOKEN=$(GITHUB_TOKEN) goreleaser --rm-dist

.PHONY: goreleaser-dry-run
goreleaser-dry-run:
	goreleaser --snapshot --skip-publish --rm-dist
