PRETTIER := npx --yes prettier@3.9.10
MARKDOWNLINT := npx --yes markdownlint-cli2@0.24.1

.PHONY: validate format lint

validate:
	@status=0; \
	for skill in skills/*/ .agents/skills/*/; do \
		[ -d "$$skill" ] || continue; \
		printf 'Validating %s\n' "$$skill"; \
		uv run .agents/skills/skill-creator/scripts/quick-validate.py "$$skill" || status=1; \
	done; \
	exit "$$status"

format:
	$(PRETTIER) --write "**/*.md"
	$(MARKDOWNLINT) "**/*.md"

lint:
	$(MARKDOWNLINT) "**/*.md"
	$(PRETTIER) --check "**/*.md"
