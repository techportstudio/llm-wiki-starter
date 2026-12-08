# Changelog

What changed in each version of the kit. This file is for the kit itself and is not copied
into projects. To bring a project up to date, see "Upgrading an existing project" in the
README (`scripts/upgrade-project`).

## 0.4.7 (2026-12-09)
- Fix: the secret check no longer mistakes words like `task-based-asynchronous-programming`
  for an `sk-` API key. `sk-` now has to start a word. Affects the pre-commit hook,
  `scripts/setup-security` and `scripts/send-upward`. Found when the hook blocked a commit of
  the approved `ui-ux-pro-max` skill, whose data links to Microsoft documentation.

## 0.4.6 (2026-12-08)
- The pre-commit secret check (rule S2) is installed automatically when a project is created
  with `--git`, and every Claude Code session reminds you when it's missing.
- New documentation: `STRUCTURE.md` (every folder and file, counts, the full workflow).

## 0.4.5 (2026-12-08)
- **Upgrades:** `scripts/upgrade-project` brings an existing project to the current kit. It
  previews first, never overwrites files you edited (the new version goes next to them as
  `.kit-new`), and backs up what it replaces. Each session says when a newer kit is available.
- **Windows:** hooks and scripts run through `scripts/py`, which finds `python3`, `python`
  or `py -3`. Before this, session memory could fail on Windows without any error.
- **Tests:** `tests/smoke.sh`, run by GitHub on Linux, macOS and Windows for every pull request.
- **More kinds upward:** `scripts/new-entry --type tool|code|source` drafts entries for the
  Second Brain's tools, components and references pages (needs the matching Second Brain update).
- No silent guessing: in replies as well as the wiki, the AI labels a guess as a guess and
  keeps working, asking only before hard-stop actions or a decision.
- Safety rules S8 (now also covers commit, push, merge and history rewrites) and S9 approved
  by the owner; no longer marked as guessed.
- Fixes: line endings on Windows (found by the new Windows test run); the example settings no longer remove the session hooks; decisions found in sources
  stay out of `wiki/decisions.md`; `.env.example` is no longer blocked; README brought up to date.

## 0.4.4 (2026-12-08)
- Decisions are written in detail: scope, what they apply to and what they don't, the
  owner's exact words. The AI shows the draft and records it only after a yes, never guesses,
  and asks one short question per decision.

## 0.4.3 (2026-12-08)
- The AI asks before every commit and push (and before merges or history rewrites).

## 0.4.2 (2026-12-08)
- Approved skills load automatically in Claude Code (`.claude/skills/`) and in Codex and
  Gemini CLI (`.agents/skills/`) via `scripts/sync-skills`; unreviewed downloads never load.
- The AI asks before recording a decision; decisions get a scope and a status.

## 0.4.1 (2026-12-08)
- Monthly cleanup reminder at session start; done tasks older than 30 days are archived;
  archive files get a summary the agent writes; task numbers continue across archives.

## 0.4.0 (2026-12-08)
- New projects link to the Second Brain automatically (`scripts/link-second-brain`, once per
  computer) and draft their registration; sessions remind you of unsent drafts. Sending
  stays a reviewed, manual step.
- README: what the kit does for a project, folder architecture and workflow.

## 0.3.0 (2026-12-08)
- Session memory hooks for Claude Code (load handoff, tasks and log at start; handoff
  reminders), `scripts/task`, `scripts/search`, `scripts/doctor`.
- `new-project` hardened; project READMEs explain that only `src/` is deployed.

## 0.2.0 (2026-12-08)
- Upward proposals use the Second Brain inbox format (`register-project`, `new-lesson`,
  `send-upward`); `digest` lists drafts not yet sent.

## 0.1.0 (2026-12-07)
- First release: `AGENTS.md` rulebook, `raw/` and `wiki/` layout, safety rules, lint, cleanup
  and `new-project`.
