# Maintaining skills

## Creating and updating skills

- Follow the repository's [skill-creator](.agents/skills/skill-creator/SKILL.md)
  when creating or updating a skill.
- Put distributable skills in `skills/<name>/` and repository tooling in
  `.agents/skills/`.
- Keep each distributable skill portable across agent runtimes. Bundle required
  resources in the skill folder and use paths relative to its `SKILL.md`.
- When behavior changes, update the affected instructions, references, examples,
  scripts, and evaluations together.

## Verification

Use `make format` to wrap Markdown prose at 80 characters and run markdownlint.
Use `make lint` to check Markdown without editing files.

Run `make validate` from the repository root to check all skills. To check a
single skill, replace `skills/cross-review` with its directory in this command.

```bash
uv run .agents/skills/skill-creator/scripts/quick-validate.py skills/cross-review
```

The validator checks structure. Run the skill's tests when available and check
changed behavior against its examples or evaluation prompts. For `cross-review`,
run `bash skills/cross-review/scripts/test_run_reviews.sh`.
