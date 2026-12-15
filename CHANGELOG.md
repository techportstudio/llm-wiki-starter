# Changelog

What changed in each version of the kit. This file is for the kit itself and is not copied
into projects. To bring a project up to date, run `scripts/upgrade-project` (`--help` explains it).

## 0.10.1 (2026-12-15)
**Automatic wiki memory commits & session-start push alerts.**
- **Opt-in `wiki-system/scripts/memory-commit`:** host-timer script (never run by AI agents) that commits and pushes `wiki/`-only changes in verified private GitHub repositories when `auto_commit_memory: true` in `config.yaml`, with pre-commit hook enforcement, push-scope guard, and non-blocking `flock`.
- **Session-start push alert:** `wiki-system/scripts/hooks/session-memory` surfaces `.claude/state/memory-push-failed.txt` at session start if a background memory push failed.
- **Upgrade & doctor fixes:** `upgrade-project` syncs missing `session:` defaults; `doctor` cleanly handles the kit template repo itself; `handoff_ref()` falls back cleanly on single-block handoffs.

## 0.10.0 (2026-12-14)
**The memory works out of sight.** Nothing new to learn; the hooks protect more and get in the way less.
- **Checkpoints.** About every `checkpoint_minutes` (default 10) the stop hook writes a small new
  file per terminal in `.claude/state/checkpoints/<terminal>/` (outside git, owner-only
  permissions, key-like text hidden): the owner's last messages, the start of the AI's last
  reply, the files this terminal's AI edited, and other changed files marked "changed by
  another terminal or by hand". Works for Claude Code and Antigravity CLI. If a chat closes
  without a handoff, the next start in that terminal shows its checkpoint. Older than 30 days:
  moved to `checkpoints/archive/`, never deleted.
- **Start text limit.** `start_max_chars` (default 9,000): above it, the least important
  sections are shortened first, each with a pointer to the full file.
- **Hooks never stall.** `hook_time_limit_ms` (default 1,000; start twice that): a slow hook
  steps aside, and the error type goes to `.claude/state/hook-error.json` for `doctor`.
- **Stale memory note** at start when code was committed after the last handoff update.
- **Join, don't own.** An upgrade puts the kit's entries into a hook file the project edited and
  keeps the project's own hooks and settings; `kit_parts` (`claude_hooks: off`, `agy_hooks: off`)
  leaves a part to the project entirely. `doctor` lists foreign hooks.
- **Search** ranks decisions, tasks, overview and topics higher and the log lower, matches
  simple word stems (`monetize` finds `monetization`) and shows the section heading.
- **Log archive** also when the log passes `log_archive_after_lines` (default 300).
- **Rulebook:** good answers and lessons are saved without asking (one-line note to the owner);
  decisions still need the owner's yes.
- Fixed: `adopt-project` in a git worktree.

## 0.9.0 (2026-12-14)
**One handoff block per terminal.** When several terminals work on one project at once (for
example a terminal host that runs Claude Code and Gemini side by side), each keeps its own
block in `wiki/handoff.md`: `## <tool> (<terminal>)` with a `- Updated: YYYY-MM-DD` line. The
terminal name comes from `LLM_WIKI_TERMINAL`; without it everything works as in 0.8.
- **Session start** shows this terminal's block first and in full, other current blocks after
  it, and blocks older than `handoff_stale_days` (default 7) as one line.
- **Unrecorded work is tracked per terminal**: only a change to this terminal's own block records
  its work; another terminal's handoff update no longer hides it. Notes are kept per terminal.
- **Size limits apply to each block** (start hook, lint, doctor); doctor lists the blocks.
- **cleanup --apply** moves blocks older than `handoff_stale_days` to `wiki/archive/handoff-blocks.md`.
- New: `wiki-system/scripts/handoff_blocks.py` (shared reader), `tests/blocks.sh`.
- **Fixes**: the agent guard no longer blocks work on the kit repository itself (recognised by
  `.kit/MAINTAINING.md` and its unfilled `config.yaml`; projects stay guarded); upgrade-project
  works when the kit folder is a git worktree.

## 0.8.0 (2026-12-14)
**The memory never interrupts project work.** The kit is a memory helper: it guards only the
memory (`wiki/`, `raw/`, `wiki-system/`) and never blocks, slows or changes the project's own
files, commits or workflow. Found on a real project: the commit guard blocked an ordinary
CHANGELOG edit, the Stop hook forced extra turns, session start wrote skill copies.
- **Commit guard checks only `wiki/` and `raw/`.** Before, removing a line like
  `## [2026-12-01] ...` or `- [ ] T-001` from ANY project file (a CHANGELOG, a test) blocked the commit.
- **Quiet by default** (`stop_hook: quiet` in `config.yaml`; a missing key means quiet): the
  Stop hook never makes the agent continue; it only notes unrecorded work, and the next session
  start shows it. `stop_hook: remind` brings back the in-session reminders.
  New mode `session-memory note` for tools without a session-end event.
- **Session start writes nothing into the project**: skill copies are only checked (run
  `sync-skills` after the owner agrees); the search for `*.kit-new` skips `node_modules`, `.venv`.
- **Secret check**: `.env.example` and `.env.<name>.example` in any folder are allowed; binary
  files are not scanned. upgrade-project now also replaces the previous kit version's
  `.git/hooks/pre-commit` (before, only pre-0.6.0 copies were recognised), also in git worktrees.
- **Gemini (Antigravity CLI) hooks**: `.agents/hooks.json` + `wiki-system/scripts/hooks/agy-hook` give
  Gemini the same memory at session start, the same memory guard (explicit allow/deny) and a
  quiet note at the end of a turn. Tested with a real Antigravity CLI session.
- **protect-paths guards only the memory**: the project's own `rules/` and `skills/` are free;
  only a real commit that skips the hooks, or setting the owner override, is blocked (not a
  command that merely mentions them); `cd DIR && rm raw/x` is understood as DIR's raw/.
- **upgrade-project never edits the project's `.gitignore`**: backups are hidden through the
  local `.git/info/exclude`.
- **AGENTS.md template** keeps only memory lines (no project layout or `rules/` process rules).
  Existing projects keep their own AGENTS.md.

Also in 0.8.0 (tested as 0.7.1 on a real project: the memory hooks never ran, and once running
they would have been fooled by app data and by any small edit to the handoff):
- **Changed files come from git** (stop and end hooks): files in `.gitignore` (app data, `.venv`,
  build output) no longer count as unrecorded work. Without git, the folder walk stays.
- **Handoff size limit** (`handoff_max_lines` 40, `handoff_max_chars` 5000 in `config.yaml`): the
  start hook warns and clips instead of cutting silently, the stop hook asks for a rewrite (a
  one-line addition no longer counts as an update), lint and doctor warn.
- **Hooks that never run are reported**: the start hook leaves `.claude/state/last-start`;
  doctor warns when commits are newer than the last start, and says to start in the project folder.
- **Several tools at once**: `WIKI.md` replaces "one tool at a time" with one handoff block per
  tool or terminal, each overwritten only by its owner.
- **Lint**: committed log headings in an older format are counted once in a note, since the
  commit guard keeps them; only new headings warn.
- **setup-security**: in a git repository it scans only files git does not ignore (no false
  alarms from `.venv` packages); works in git worktrees; file names starting with `-` can no
  longer hide a match.
- Work committed during a session without a handoff update now counts as changed (git log since
  the handoff), not only uncommitted files. The too-long reminder has its own 30-minute throttle.
- `handoff_max_lines: 0` or `handoff_max_chars: 0` turns that limit off. The start hook shows the
  handoff up to the line limit. Doctor warns about hooks that never ran only when Claude Code
  did recent work (AI-Tool trailers), and no longer crashes without `wiki/handoff.md`.

## 0.7.0 (2026-12-11)
Real projects showed that the AI keeps the handoff current (the one step a hook enforces) and
skips the rest: decisions and lessons ended up only in the log, which scrolls out of view,
and requirements given in an earlier chat never reached the wiki. This version makes the
memory that matters load at every start and gives it one moment to be saved.
- **`wiki/brief.md`** (new): the owner's goal, requirements in their words, limits, out of
  scope, and where they came from (an earlier chat, note or document). Loaded at every session
  start; an empty brief tells the AI to ask the owner. Upgrades add it to existing projects.
- **Session start loads more** (Claude Code hook): the brief, the `active` decisions with
  their scope, and the git branch and uncommitted files, from git itself rather than the
  handoff's own words. The reading order in `WIKI.md` and `AGENTS.md` says the same.
- **Session review**: before the handoff, the AI lists draft decisions, lessons and overview
  or brief fixes and asks the owner once to save them. The Stop hook and
  `prompts/handoff.md` ask for it; the handoff also records verified versus not yet tested.
- **Chat-only sessions**: decisions and requirements are often settled in conversation with
  no file changed, so the handoff reminder never fired. After `chat_review_after_messages`
  owner messages (new in `config.yaml`, default 8, 0 = off) with nothing saved to the memory,
  the Stop hook asks once per session to check the chat; the AI stays silent if there is
  nothing. Task notifications and tool results are not counted as owner messages.
- **Shorter decisions**: five required lines (Date and Status, By, Decision, Scope, the owner's
  words); `Applies to` merged into `Scope: specific: ...`; the rest optional. Lint follows.
- **Log type `change`** for code or content built, fixed or tested; `decision` is kept for
  recorded `D-` entries.
- **Lint**: `shareable: never` is valid (keeps a lesson inside the project); `wiki/log.md` is
  not held to the 150-line page limit (it is append-only; cleanup archives it); a topic page
  without source links is flagged only for entity and concept pages, not comparisons or
  syntheses.
- `new-project` next steps start with the first session filling the brief.
- Existing projects: `upgrade-project` adds `wiki/brief.md`; the new decisions, lessons,
  log, handoff and index templates arrive as `.kit-new` next to the project's own pages.
  Decisions in the old format (`Scope: specific` plus `Applies to:`) are still read.
- The handoff hooks ignore memory pages saved after the handoff (the session review), so
  saving decisions no longer reports a missing handoff.

## 0.6.3 (2026-12-10)
- Removed the empty `engines/` and `examples/` folders from new projects: nothing used them.
  `providers/` (services stay off until approved), `output/` and `src/` stay. Existing
  projects keep their copies.
- `config.yaml`: `decisions_pending` removed (an old copy of the table in `wiki/status.md`,
  already missing one decision; nothing read it). Upgrades remove it from older projects
  (backup first). `paths`, `steps` and `source_id_prefix` are marked informational: no
  script reads them.
- `setup-security` no longer points to `examples/README.md` for the path-protection hook.
- Path protection (Claude Code) blocked deleting any path containing `wiki/` or `raw/`,
  also the project's own folders (`src/assets/raw/old.png`, `build/wiki/page.html`). It now
  blocks only the project's root `wiki/` and `raw/` (relative, `./` or absolute paths).
- `FAQ.md` removed, and the README cut to a short page: what the kit does, how it builds on
  Karpathy's LLM wiki, why it matters, how to start. Details live in `STRUCTURE.md`,
  `wiki-system/WIKI.md` and each script's `--help`. Neither file is copied into projects.
- `STRUCTURE.md` rewritten: sizes of the kit and of a new project, every folder and file
  with its purpose, and the workflows as diagrams, including how the AI finds an answer in
  the project and why it searches that way.
- `WIKI.md`: one tool at a time on the memory; commit before switching tools, pull before
  starting, so log, handoff and tasks never conflict.

## 0.6.2 (2026-12-10)
- **Memory rules and project rules never cover the same thing.** `wiki-system/` governs only
  the memory (`wiki/`, `raw/`, log, handoff, decisions) and never the project; the project's
  rules govern everything else and never the memory. A project rule about the memory is not
  valid: the AI follows `wiki-system/` and tells the owner. Stated in `AGENTS.md`, `WIKI.md`
  and at the top of `rules/owner-rules.md`, `rules/security.md` and `rules/style.md`.
- Memory lines removed from the project's starter rules (they were repeats of the kit's own):
  approval for deleting, moving or archiving in `wiki/`/`raw/` and the decision draft step
  (`owner-rules.md`), and "never commit `raw/private/`" (`security.md`, now in
  `wiki-system/safety.md`). Projects made earlier keep their files as they are.

## 0.6.1 (2026-12-10)
- **`PROJECT.md` became `wiki/overview.md`**, the one overview page of Karpathy's pattern: the
  project at a glance (what it is, stack, where code, images and files live, how to run and
  deploy). One map instead of two, read right after `WIKI.md` and listed first in
  `wiki/index.md`. Every AI reads it first, so it stays short: only the current state, under
  60 lines (lint warns). When something changes the old line is overwritten, not appended to;
  history stays in git and `wiki/log.md`. The page itself is never deleted. `AGENTS.md`, `CLAUDE.md` and
  `GEMINI.md` point to it; `adopt-project` writes the code folders it found there.
- `wiki/index.md` stays current: `build-index --check`; lint and doctor warn when the catalog
  is out of date. Claude Code's session start now loads the catalog (up to 25 entries) with
  the handoff, tasks and log. Doctor lists the entry file, memory guide, overview and index.
- `.kit/MAINTAINING.md`: in the kit repository, `AGENTS.md` tells AI tools that the files are
  templates and to follow this note instead (projects have no `.kit/` folder).
- Review fixes: new-project's next steps, upgrade-project help, README, FAQ, project README and
  STRUCTURE counts brought up to date; lint checks that `wiki-system/WIKI.md` and
  `wiki/overview.md` exist. Projects made with 0.6.0 keep their `PROJECT.md` (the project's own
  file; upgrades never touch it).

## 0.6.0 (2026-12-10)
- **The wiki system and the project no longer share files.** Everything the wiki system needs
  (its rulebook, memory safety, wiki writing style, prompts, page templates, its
  `ingest-source` skill and all project scripts and hooks) moved into `wiki-system/`. It is the
  same in every project, only a kit upgrade changes it, the Claude Code hook blocks AI edits
  to it, and nothing about the project is written there. Plan:
  `.kit/plans/2026-12-10-separate-kit-from-project.md`.
- **`AGENTS.md` is now the project's own short file**: it sends every tool to
  `wiki-system/WIKI.md`, repeats the key memory rules in case a tool does not follow the
  link, and states the scope (the wiki system governs only the memory; architecture, code,
  design, style, workflow and git practice follow the project's own guide and rules, never
  overridden; memory safety always applies, conflicts are reported to the owner).
- **Two guides.** `AGENTS.md` sends every tool to guide 1, `wiki-system/WIKI.md` (how the memory
  works), and guide 2, the new `PROJECT.md` (the project's own: what it is, stack,
  architecture, where code, images and other files live, how to run, build and deploy).
  `CLAUDE.md` and `GEMINI.md` import `@AGENTS.md`, `@wiki-system/WIKI.md` and `@PROJECT.md`,
  so Claude Code and Gemini CLI load all three automatically (both support `@` imports). Codex
  reads `AGENTS.md` by itself and follows it to the guides; key rules are repeated there.
  `adopt-project` writes the code folders it found into `PROJECT.md`.
- **The wiki works as in Karpathy's LLM wiki pattern.** `wiki/index.md` is a catalog: every
  source and topic page with its link, one-line summary, date and source count, grouped by
  type (`build-index`). Topic pages have a `type` (entity, concept, comparison, overview,
  synthesis) and a `summary`; lint warns when one is missing. Ingest: discuss the key
  takeaways with the owner first, then update every related entity and concept page (often
  10-15) with cross-links. Query: a good answer is saved, after the owner agrees, as a
  comparison or synthesis page (plus a `shareable: yes` lesson if other projects could use it).
  Lint also looks for concepts without a page, missing cross-links and gaps, and suggests new
  questions and sources.
- Proposals (`wiki/proposals/`) now record who wrote them (`By:`, `Changed:`), like every
  other entry; lint warns when missing. They cover `AGENTS.md` and `PROJECT.md` too.
- `rules/safety.md` is split: memory safety (S2, S3, S4, S9, no deleting memory) in
  `wiki-system/safety.md`; the project's starter defaults (S1, S5 to S8: secrets in code,
  packages, running code, incidents, asking before commit, push, deploy or spending) in the
  new `rules/security.md`. `rules/style.md` keeps only the project's voice and conventions;
  how wiki pages are written is in `wiki-system/style.md`.
- **Commands moved**: `scripts/<name>` is now `wiki-system/scripts/<name>` in projects. The
  kit's top-level `scripts/` holds only the kit tools (`new-project`, `upgrade-project`,
  `adopt-project`); projects get none of them.
- **`upgrade-project`**: since 0.6.0 the project's own files (`AGENTS.md`, `CLAUDE.md`,
  `GEMINI.md`, `README.md`, `rules/`, the skills READMEs, `.gitignore`, `.gitattributes`,
  `.env.example`) are never touched. Moving an older project to 0.6.0: kit files go to
  `wiki-system/` (old copies removed only if unedited, always backed up, empty folders
  removed); `AGENTS.md`, `rules/owner-rules.md` and `rules/style.md` get the new project versions
  with every line the project had added kept at the end ("Kept from the old ...") and the old
  file backed up; the kit's hook paths in `.claude/settings.json` and the kit's own
  `.git/hooks/pre-commit` are moved (a different hook is reported, not changed); in memory
  pages only the kit's own lines get the new paths. `wiki-guard` lets the old
  `wiki/_templates/` move out of `wiki/`.
- **`adopt-project`**: `wiki-system/` is reserved; a project's own `scripts/` folder no longer
  conflicts; `AGENTS.md` records the code folders it found.
- `sync-skills` loads the wiki system's skills from `wiki-system/skills/` plus the project's
  approved `skills/`. `config.yaml` stays in place with the same fields.
- Smoke tests: new layout (short `AGENTS.md`, no project text in `wiki-system/`, hook blocks
  edits to `wiki-system/`), an upgrade from v0.5.2 that keeps the project's lines, moves the
  hooks and passes the commit guard, and adopting with a project's own `scripts/` folder.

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
