# Wrappers for `sbx env` that layer the git-ignored sbxenv.local.yaml over sbxenv.yaml.
#
#   make run ARGS=--force
#   make exec CMD="npm test"
#   make clone URL=https://github.com/org/repo.git [REPO=repo] [REF_FORMAT=reftable]
#   make git-identity [GIT_NAME="Your Name" GIT_EMAIL=you@example.com]

SBXENV_FILES := sbxenv.yaml $(wildcard sbxenv.local.yaml)

# Extra flags passed to the sbx subcommand
ARGS ?=
# Command run by `make exec`
CMD ?= bash

# Repository to clone, and its directory name (defaults to the URL's basename)
URL ?=
REPO ?= $(basename $(notdir $(URL)))
# Ref storage for new clones. Empty is git's default; `reftable` needs git 2.45+ and avoids
# branch names that differ only in case colliding as files on macOS.
REF_FORMAT ?=

# Identity written by `make git-identity`. Not NAME/EMAIL: git reads $EMAIL itself.
GIT_NAME ?=
GIT_EMAIL ?=

SBX_ENV = sbx env
# Sandbox name, as set by `name:` in sbxenv.yaml
SANDBOX ?= $(shell sed -n 's/^name: *//p' sbxenv.yaml)

.DEFAULT_GOAL := help
.PHONY: help plan create run setup exec rm clone git-identity

help:
	@echo "usage: make <plan|create|run|setup|exec|rm> [ARGS=...] [CMD=...]"
	@echo "       make clone URL=<url> [REPO=<name>] [REF_FORMAT=reftable]"
	@echo "       make git-identity [GIT_NAME=<name> GIT_EMAIL=<email>]"
	@echo "files: $(SBXENV_FILES)"

plan create rm:
	$(SBX_ENV) $@ $(SBXENV_FILES) $(ARGS)

run: setup
	$(SBX_ENV) run $(SBXENV_FILES) $(ARGS)

# Host setup before `run`. Double-colon so kits can add steps in their own .mk file. The checks
# only warn, and stay silent when sbx is missing or its output isn't recognised. stdin is /dev/null
# because on a terminal `sbx policy ls` prompts for a policy instead, and the capture hides it.
setup:: git-identity
	@if command -v sbx >/dev/null 2>&1; then \
		pol=$$(sbx policy ls </dev/null 2>&1); \
		if printf '%s\n' "$$pol" | grep -q 'not signed in'; then \
			echo "warning: sbx is not logged in. Run: sbx login" >&2; \
		elif printf '%s\n' "$$pol" | grep -q 'not been initialized'; then \
			echo "warning: sbx has no network policy. Run: sbx policy init <allow-all|balanced|deny-all>" >&2; \
		fi; \
	fi

# Flags go before the files: `sbx env exec` reads everything before `--` after them as a path.
exec:
	$(SBX_ENV) exec $(ARGS) $(SBXENV_FILES) -- $(CMD)

# Clone URL bare into .repos/REPO.git and add a worktree of its default branch at src/REPO.
# Not `git clone --bare`: it sets no fetch refspec, so origin/* is never updated and every remote
# branch becomes a local one. The fetch is the equivalent of
# `--depth=1 --no-single-branch --filter=blob:none`.
# Bare repos take --git-dir, not -C, which fails under safe.bareRepository=explicit.
clone:
	@test -n "$(URL)" || { echo "usage: make clone URL=<url> [REPO=<name>]" >&2; exit 1; }
	@set -e; \
	repo="$(CURDIR)/.repos/$(REPO).git"; tree="$(CURDIR)/src/$(REPO)"; \
	if [ -e "$$repo" ] || [ -e "$$tree" ]; then echo "$(REPO) already exists" >&2; exit 1; fi; \
	git init --quiet --bare $(if $(REF_FORMAT),--ref-format=$(REF_FORMAT)) "$$repo"; \
	git --git-dir="$$repo" remote add origin "$(URL)"; \
	git --git-dir="$$repo" config remote.origin.promisor true; \
	git --git-dir="$$repo" config remote.origin.partialclonefilter blob:none; \
	git --git-dir="$$repo" fetch --quiet --depth=1 --filter=blob:none origin; \
	git --git-dir="$$repo" remote set-head origin --auto >/dev/null; \
	branch=$$(git --git-dir="$$repo" symbolic-ref --short refs/remotes/origin/HEAD | sed 's|^origin/||'); \
	git --git-dir="$$repo" symbolic-ref HEAD "refs/heads/$$branch"; \
	git --git-dir="$$repo" worktree add --quiet --track -b "$$branch" "$$tree" "origin/$$branch"; \
	git --git-dir="$$repo" config --replace-all include.path ../../.gitidentity/repos.gitconfig '\.gitidentity/'

# Points the wrapper and every bare clone at their identity file in .gitidentity, writing it first
# when GIT_NAME and GIT_EMAIL are given. Include paths are relative to the repo's config file, so
# they also hold inside the sandbox. Exits 1 if any repo resolves no identity. Safe to rerun.
git-identity:
	@set -e; \
	if [ -n "$(GIT_NAME)$(GIT_EMAIL)" ]; then \
		if [ -z "$(GIT_NAME)" ] || [ -z "$(GIT_EMAIL)" ]; then \
			echo "set both GIT_NAME and GIT_EMAIL" >&2; exit 1; \
		fi; \
		for f in wrapper repos; do \
			: > ".gitidentity/$$f.local.gitconfig"; \
			git config -f ".gitidentity/$$f.local.gitconfig" user.name "$(GIT_NAME)"; \
			git config -f ".gitidentity/$$f.local.gitconfig" user.email "$(GIT_EMAIL)"; \
		done; \
	fi; \
	git config --replace-all include.path ../.gitidentity/wrapper.gitconfig '\.gitidentity/'; \
	for repo in .repos/*.git; do \
		if [ -d "$$repo" ]; then \
			git --git-dir="$$repo" config --replace-all include.path ../../.gitidentity/repos.gitconfig '\.gitidentity/'; \
		fi; \
	done; \
	failed=; \
	report() { \
		n=$$(git -C "$$2" config user.name || true); e=$$(git -C "$$2" config user.email || true); \
		echo "$$1: $$n <$$e>"; \
		if [ -z "$$n" ] || [ -z "$$e" ]; then failed=1; fi; \
	}; \
	report wrapper .; \
	for tree in src/*; do \
		if [ -d "$$tree" ]; then report "$${tree#src/}" "$$tree"; fi; \
	done; \
	if [ -n "$$failed" ]; then \
		echo 'No git identity. Run: make git-identity GIT_NAME="Your Name" GIT_EMAIL=you@example.com' >&2; \
		exit 1; \
	fi

-include $(wildcard .sbx/*/*.mk)
