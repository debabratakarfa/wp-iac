# TrueWordPress Enterprise: local checks and tests (OpenTofu)
#
#   make check      everything that needs no cloud account and no Docker
#   make lint       tflint + trivy (Docker)
#   make floci      deploy the AWS module to Floci, a local AWS emulator (Docker)
#   make all        check + lint + floci

STACKS  := aws gcp linode
TOFU    ?= tofu
DOCKER  ?= docker

.PHONY: all check fmt fmt-check init validate test bootstrap lint tflint trivy floci lock clean help

help:
	@sed -n '3,7p' Makefile | sed 's/^# \{0,1\}//'

all: check lint floci

check: fmt-check validate test bootstrap

fmt:
	$(TOFU) fmt -recursive infra

fmt-check:
	$(TOFU) fmt -check -recursive infra

init:
	@for s in $(STACKS); do \
	  echo "==> init $$s"; \
	  (cd infra/stacks/$$s && $(TOFU) init -backend=false -input=false >/dev/null) || exit 1; \
	done
	@cd infra/tests/floci && $(TOFU) init -backend=false -input=false >/dev/null

validate: init
	@for s in $(STACKS); do \
	  echo "==> validate $$s"; \
	  (cd infra/stacks/$$s && $(TOFU) validate) || exit 1; \
	done
	@echo "==> validate floci"; cd infra/tests/floci && $(TOFU) validate

test: init
	@for s in $(STACKS); do \
	  echo "==> test $$s"; \
	  (cd infra/stacks/$$s && $(TOFU) test) || exit 1; \
	done

bootstrap:
	@echo "==> bootstrap script"
	@scripts/check-bootstrap.sh

lint: tflint trivy

tflint:
	$(DOCKER) run --rm -v "$(CURDIR):/data" -w /data/infra ghcr.io/terraform-linters/tflint --recursive

trivy:
	$(DOCKER) run --rm -v "$(CURDIR):/src:ro" aquasec/trivy:latest config --exit-code 1 --severity HIGH,CRITICAL /src/infra

floci:
	scripts/test-floci.sh

# Refresh provider lock files for macOS (Intel + Apple silicon) and Linux
lock:
	@for d in infra/stacks/aws infra/stacks/gcp infra/stacks/linode infra/tests/floci; do \
	  echo "==> lock $$d"; \
	  (cd $$d && $(TOFU) providers lock -platform=darwin_amd64 -platform=darwin_arm64 -platform=linux_amd64 -platform=linux_arm64 >/dev/null) || exit 1; \
	done

clean:
	find infra -type d -name .terraform -prune -exec rm -rf {} +
