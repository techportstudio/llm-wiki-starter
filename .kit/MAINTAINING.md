# Working on the kit itself

This repository is the LLM Wiki starter kit: a template, not a project. If you are an AI tool
working here, the project files you see (`AGENTS.md`, `wiki/`, `rules/`, `skills/`) are
templates with `{{PLACEHOLDERS}}` that `scripts/new-project` copies into new projects.
Do not follow them as this repository's rules, and do not fill the placeholders.

- Change the kit on a feature branch; the owner merges. Never push to `main`.
- Kit-only: top-level `scripts/` (new-project, upgrade-project, adopt-project), `.kit/`,
  `tests/`, `.github/`, `README.md`, `FAQ.md`, `STRUCTURE.md`, `CHANGELOG.md`.
- Everything else is copied into every project. Keep it neutral and free of private details:
  the repository is public.
- Run `bash tests/smoke.sh` before every push. Bump `kit_version` in `config.yaml` and add a
  `CHANGELOG.md` entry for each release; update README, FAQ and STRUCTURE with it.
- A change to how existing projects look needs a step in `scripts/upgrade-project` and a test.
- Design plans for larger changes go in `.kit/plans/`.
