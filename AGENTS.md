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

From the repository root, validate each changed skill. Replace `skills/cross-review`
with the path to the skill you changed.

```bash
uv run .agents/skills/skill-creator/scripts/quick-validate.py skills/cross-review
```

The validator checks structure. Run the skill's tests when available and check
changed behavior against its examples or evaluation prompts. For `cross-review`,
run `bash skills/cross-review/scripts/test_run_reviews.sh`.
