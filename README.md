# Skills to pay the bills

A collection of personal agent skills 🛠️

[![Play Gangstarr music video](https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcSWbX2BpzkJ2WM_hBSzBDULhJ1chyHGhYyceGndVYWLWAsJsAzHmWt7xi2V)](https://www.youtube.com/watch?v=8KgtGs1ny0k)

Each skill follows the open Agent Skills format: a folder containing a SKILL.md
(markdown with YAML frontmatter) plus optional references/, scripts/, and
evals/. The format is portable across any agent runtime that supports it.

## Installing a skill

The exact install method depends on the runtime. Common paths are below.

### Claude apps (desktop, web, and mobile)

Skills are uploaded to your Claude.ai account and become available everywhere
you sign in - desktop app, web, and mobile.

1. **Enable the prerequisite once.** In Claude, open `Settings → Capabilities`
   and turn on **Code Execution and File Creation**. Skills will not run without
   this.
2. **Package the skill folder as a ZIP.** From the repo root:

   ```bash
   zip -r <skill-name>.zip skills/<skill-name>
   ```

   The ZIP must contain the skill folder with `SKILL.md` inside.

3. **Upload it.** In Claude, open `Settings → Customize → Skills`, click the `+`
   button, choose **Upload**, and select the ZIP. The skill appears in your list
   immediately and stays private to your account.
4. **Use it on mobile.** Sign in to the Claude mobile app with the same
   account - your skills sync automatically.

### Claude Code (CLI)

Copy the skill folder into your skills directory:

```bash
cp -R skills/<skill-name> ~/.claude/skills/
```

### Codex

To use a skill across your projects, copy its folder to `~/.agents/skills/`. Run
this example from the root of this repository.

```bash
mkdir -p ~/.agents/skills
cp -R skills/<skill-name> ~/.agents/skills/
```

In Codex, type `$` in the prompt and select `$<skill-name>`. If the skill
doesn't appear, restart Codex.

### Other runtimes

Place the skill folder wherever the runtime loads skills from - consult its docs
for the path.
