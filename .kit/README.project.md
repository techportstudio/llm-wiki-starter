# {{PROJECT_NAME}}

A project workspace built on the LLM wiki pattern: raw sources in `raw/` are
compiled by an AI agent into an interlinked Markdown wiki in `wiki/`, governed by
the rulebook in `AGENTS.md`.

- Agents: start with `AGENTS.md` (Claude Code and Gemini CLI read their pointer files).
- Owner: check `wiki/status.md` for pending decisions and `rules/controls.md` for
  which protections are enforced versus written policy.
- Scripts need `bash` and `python3` (macOS, Linux, WSL or Git Bash).
