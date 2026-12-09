# Changelog

What changed in each version of the kit. This file is for the kit itself and is not copied
into projects. To bring a project up to date, see "Upgrading an existing project" in the
README (`scripts/upgrade-project`).

## 0.5.2 (2026-12-09)
- **New `scripts/adopt-project` (kit only).** Brings a project started without the kit to the
  kit: preview first, `--apply` after you agree. Only new files are added; the project's own
  files are never changed, moved, overwritten or deleted, and its code stays where it is.
  All or nothing: a taken reserved path (`wiki/`, `raw/`, `rules/`, `skills/`, `config.yaml`,
  `AGENTS.md`, `CLAUDE.md`, `GEMINI.md`, `.claude/settings.json`, a kit script name) stops it
  before anything is written. With git: refuses uncommitted changes, works on a new branch
  `kit-adopt`, one commit. Without git: lists the added files in `.kit-adopt-added.txt`.
  `README.md` and `.gitattributes` are never added; `.gitignore` gets security lines only.
  It reports git hooks of the project's own and files that look like they hold a key.
- `config.yaml` of an adopted project has `adopted: "YYYY-MM-DD"`. `upgrade-project` then
  never adds, replaces or removes its `README.md`, `.gitignore` or `.gitattributes`.
- Plan: `.kit/plans/2026-12-09-adopt-existing-project.md`. Smoke tests cover adoption with and
  without git, every reserved conflict, uncommitted changes, and upgrading an adopted project.

## 0.5.1 (2026-12-09)
- **Nothing in the memory is deleted.** New `scripts/hooks/wiki-guard`, run by the pre-commit
  check. It blocks a commit that deletes a wiki page, a decision (`D-`), lesson (`L-`), task
  (`T-`), source row (`SRC-`) or log heading, or changes or deletes a file in `raw/`.
  Moving entries (for example into `wiki/archive/` by `scripts/cleanup`) and changing their
  text or status still work. Owner-only override: `WIKI_GUARD_OWNER_OK=1 git commit`.
- **Path protection is on by default in Claude Code.** `.claude/settings.json` now runs
  `scripts/hooks/protect-paths` before Edit, Write, MultiEdit and Bash. It blocks edits to
  `rules/`, `skills/`, `.env` and existing `raw/` files, edits that remove wiki entries,
  `--no-verify`, the owner override, and `rm` / `git rm` in `wiki/` or `raw/`.
  `examples/claude-settings.example.json` was removed.
- **Who did what.** AGENTS.md rule 12: each entry the AI adds says
  `By: <tool> (<model>), YYYY-MM-DD`, and a change adds a `Changed:` line instead of
  overwriting. Log headings end with `| <tool> (<model>)`, commits with `AI-Tool:`. Templates
  updated: decisions, lessons, tasks, log, catalog and sources (new By column), source and
  topic pages (`created_by`, `updated_by`), handoff. `scripts/task add|done --by "Tool (model)"`
  (or `$LLM_WIKI_AGENT`). `scripts/cleanup`, `upgrade-project` and `new-project` sign their log
  entries. `scripts/lint` warns about entries without `By`; write `By: unknown` for older
  ones, never guess.
- `upgrade-project` never overwrites or removes the project's memory pages (`wiki/*.md`,
  `wiki/topics/`, `wiki/sources/`), even unedited ones: a new kit version is saved as
  `.kit-new` to merge. Upgrades therefore always pass the commit guard.

## 0.5.0 (2026-12-09)
- **Self-contained projects.** The kit no longer links projects to an outside knowledge base.
  Removed: `scripts/link-second-brain`, `register-project`, `new-lesson`, `new-entry`,
  `send-upward` and `_upward.sh`; the `central_inbox` section of `config.yaml`; the automatic
  link and registration draft in `new-project` (`--inbox` and `--no-link` are gone); the
  Second Brain checks and reminders in `doctor`, `digest` and the session hook; and
  `search --central`. A separate knowledge base can still read a project's wiki from
  outside, read-only; the project needs no setting for that.
- Lessons that could help other projects are marked `shareable: yes` in `wiki/lessons.md`.
  `wiki/proposals/` now holds only proposed changes to `rules/` and `skills/`.
- Rules: AGENTS.md rule 10 is now "Self-contained"; safety rule S9 reworded to match;
  `rules/controls.md`, `owner-rules.md` and `style.md` updated.
- **Upgrades remove what the kit dropped.** `scripts/upgrade-project` now removes files the
  kit no longer ships if you never edited them (edited ones are kept and listed) and removes
  retired `config.yaml` sections. Everything removed is backed up to `.kit-backup/<date>/`.
  Upgrading a 0.4.x project therefore cleans out the old link.
- Tests: new projects must not mention an outside knowledge base; an upgrade from 0.4.6 must
  remove the link without losing the owner's files.
- **Entry format checks in `scripts/lint`** (warnings only, nothing is changed): decisions
  (required fields, status, scope, superseded links), lessons (date, evidence, tag,
  `shareable: yes|no`), tasks (`- [ ] T-001 text`), log headings, catalog rows (name, path,
  dependencies; path exists), source rows (SRC-0001 IDs, title, origin, captured date, raw
  path) and proposals (status line). Duplicate IDs are reported too.
- CI, temporary: the macOS test no longer fails the workflow, because GitHub has not
  assigned a macOS runner since 2026-12-08 (the job never starts). Linux and Windows must
  still pass. To be removed once macOS runs again; review by 2027-01-09.
- Fix (was 0.4.7 in an unmerged pull request): the secret check no longer mistakes words like
  `task-based-asynchronous-programming` for an `sk-` API key; `sk-` now has to start a word.
  Affects the pre-commit hook and `scripts/setup-security`.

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
