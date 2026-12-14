.DEFAULT_GOAL := help
.PHONY: help check skills test onboarding latency manifest install install-dry uninstall budget

help: ## Show this help
	@grep -hE '^[a-z-]+:.*?## ' $(MAKEFILE_LIST) | awk -F':.*?## ' '{printf "  \033[36m%-14s\033[0m %s\n", $$1, $$2}'

check: skills test onboarding latency ## Run every check

skills: ## Validate every SKILL.md and check the plugin manifest is current
	@python3 -I scripts/skills.py check

manifest: ## Rebuild .claude-plugin/marketplace.json from the skill folders
	@python3 -I scripts/skills.py build

test: ## Portability: does this behave the same on macOS and Linux?
	@./tests/portability.sh

onboarding: ## Install and profile wiring against temporary home folders
	@./tests/profile.sh

latency: ## Hook and status-line timings against the published budgets
	@./tests/hook-latency.sh

budget: ## Print the always-on context cost of the installed Claude config
	@echo "Always-on files (loaded in full on every request):"
	@cd $${CLAUDE_HOME:-$$HOME/.claude} && wc -c CLAUDE.md $$(grep -o '^@[^ ]*' CLAUDE.md | sed "s#^@~/#$$HOME/#; s#^@##")
	@echo
	@echo "Published skills (~100 tokens each at idle, body loads on match): $$(find skills -name SKILL.md | wc -l | tr -d ' ')"

install-dry: ## Show what installing would change
	@./install.sh --config

install: ## Link skills into every harness found, plus the Claude Code config
	@./install.sh --apply --config

uninstall: ## Remove only the links that point back at this repo
	@./install.sh --uninstall
