.PHONY: check lint lint-fix lint-md lint-md-fix fmt-check format lint-sh lint-budget token-report test coverage coverage-native install-prereqs stamp

include versions.mk

# `check` is the default target and the gate CI mirrors.
check: lint test

lint: install-prereqs lint-md fmt-check lint-sh lint-budget

lint-fix: install-prereqs lint-md-fix format

lint-md:
	@[ -d node_modules/@couimet/markdownlint-config ] || { echo 'Missing npm dependencies: run `npm install` first.'; exit 1; }
	./node_modules/.bin/markdownlint-cli2 "**/*.md"

lint-md-fix:
	@[ -d node_modules/@couimet/markdownlint-config ] || { echo 'Missing npm dependencies: run `npm install` first.'; exit 1; }
	./node_modules/.bin/markdownlint-cli2 --fix "**/*.md"

# Size budget and the script-header convention, both per ADR 005. A skill over
# its cap must earn a line in skills/.budget-allowlist, which is a backlog
# rather than a settings file.
lint-budget:
	./scripts/token-budget.sh --check
	./scripts/check-script-headers.sh

# What each skill costs: file bytes per invocation, description bytes per
# session. Not part of `check` -- it reports, it does not gate.
token-report:
	./scripts/token-budget.sh

fmt-check:
	npx --yes prettier@$(PRETTIER_VERSION) --check .

format:
	npx --yes prettier@$(PRETTIER_VERSION) --write .

lint-sh: install-prereqs
	find . -type f \( -name '*.sh' -o -name '*.bash' \) \
		-not -path '*/.claude-work/*' -not -path '*/.history/*' -not -path '*/demo/*' \
		-not -path '*/.git/*' -not -path '*/node_modules/*' -not -path './coverage/*' \
		-exec shellcheck {} +

test: install-prereqs lint-sh
	bats bats-tests/

# Runs the BATS suite under kcov and writes a Cobertura report to coverage/.
# Optional: not part of `check`. Runs in Docker, because kcov needs Linux and
# writes an empty report on macOS; the image mirrors the CI coverage job.
coverage:
	./scripts/coverage-docker.sh

# The same run with a native kcov, for Linux and CI.
coverage-native:
	./scripts/shell-coverage.sh

install-prereqs:
	@ok=true; \
	command -v node >/dev/null 2>&1 || { echo "Missing: node — install it: brew install node@24"; ok=false; }; \
	command -v bats >/dev/null 2>&1 || { echo "Missing: bats — install it: brew install bats-core"; ok=false; }; \
	if command -v shellcheck >/dev/null 2>&1; then \
	  ver=$$(shellcheck --version | grep '^version:' | awk '{print $$2}'); \
	  [ "$$ver" = "$(SHELLCHECK_VERSION)" ] || { echo "Wrong shellcheck version: $$ver (expected $(SHELLCHECK_VERSION)) — update it: brew upgrade shellcheck"; ok=false; }; \
	else \
	  echo "Missing: shellcheck — install it: brew install shellcheck"; ok=false; \
	fi; \
	$$ok || { echo; echo "Install the missing prerequisites above, then re-run."; exit 1; }

stamp:
	scripts/stamp-skills.sh
