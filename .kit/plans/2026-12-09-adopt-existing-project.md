# Plan: bring an existing project to the starter kit (`adopt-project`)

- Status: proposed, 2026-12-09. Nothing is built yet. The owner approves this plan before any code.
- By: Claude Code (Opus 5.5), 2026-12-09
- Where: kit-only (`.kit/` is never copied into projects).
- Marks: **checked** = read in the kit's code on this date; **not tested** = the reasoning still
  needs a test; **open** = the owner decides.

## Goal

A project that already exists (its own code, structure, history) gets the kit's memory and rules
(AGENTS.md, `wiki/`, `rules/`, checks). Its code, architecture, build and tests keep working
exactly as before. Afterwards it is a normal kit project: `lint`, `doctor`, `upgrade-project`
and any tool that reads kit projects from outside see the same format as a project made with
`new-project`. The kit format does not change for adopted projects. There is one format.

## Hard rules

1. **The code is never touched.** No project file is changed, moved, renamed or deleted. The
   only exception is `.gitignore`, and only after the owner approves (see "Shared files").
2. **History is kept and undo is easy.** Everything is one commit on a new branch (`kit-adopt`).
   The current branch and `main` are not touched. To undo, the owner deletes the branch.
3. **Refuse to start** (and write nothing) when:
   - the folder is not a git repository (without git there is no easy undo);
   - there are uncommitted changes;
   - it is already a kit project (`config.yaml` with `kit_version`). Use `upgrade-project` instead.
4. **Preview first.** The default run only prints the plan. Files are written only with
   `--apply`, after the owner says yes.
5. **All or nothing.** If any reserved path below is already taken, nothing is written at all.
   The command lists every conflict and the owner's options. It never resolves a conflict itself.
6. **Nothing is overwritten.** A file is added only where no file exists.

## Every kit path, and what happens to it

| Kit path | If it does not exist | If it already exists |
|---|---|---|
| `wiki/`, `raw/`, `rules/`, `skills/` | added | **stop**: the guards would apply kit rules to the project's own files (`raw/` read-only; `rules/`, `skills/` blocked for AI edits; wiki pages undeletable). checked: `scripts/hooks/protect-paths`, `scripts/hooks/wiki-guard` |
| `config.yaml` | added, filled | **stop**: scripts and outside tools look for it at the root. No alternative name is supported, on purpose (one format). Options: the owner renames the project's own config (a code change, tested by the owner) or does not adopt |
| `AGENTS.md`, `CLAUDE.md`, `GEMINI.md` | added | **stop**: the project already has AI instructions. Options: (a) move its project rules into `rules/style.md` or `rules/owner-rules.md` (proposal flow) and let the kit files take the place; (b) rename the old file and link to it from `wiki/status.md`. The owner chooses, then runs the command again |
| `.claude/settings.json` | added | **stop**: the kit's protection hooks live there. The owner merges the two by hand (JSON cannot be appended safely) |
| `scripts/<kit script>`, `scripts/hooks/*`, `prompts/*.md` | added | **stop** for that file: the kit's own workflows call these names. Other files in `scripts/` or `prompts/` are fine. **open**: stop, or add the kit's version under another name? |
| `engines/`, `providers/`, `examples/`, `output/` README files | added | skipped, with a note (guidance only, nothing depends on them) |
| `.env.example` | added | skipped |
| `src/` | not created | not touched: the code stays where it is (see "Code location") |
| `README.md` | not created | not touched: the project's README stays the project's |
| `.gitattributes` | not added | not touched: `* text=auto eol=lf` would change line endings in every file. Upgrades compare files ignoring line endings, so it is not needed. checked: `same_text` in `scripts/upgrade-project` |
| `.gitignore` | added (security lines only) | the owner approves appending one marked block with the **security lines only** (secrets, `.env`, `raw/private/`, `.claude/state/`, `.claude/settings.local.json`, `.kit-backup/`). The kit's cache lines (`build/`, `dist/`, `tmp/`...) are left out: ignoring a folder the project commits would silently stop new files there from being added |
| `.github/`, `tests/` | never (kit-only) | not touched |

## Code location

The kit's AGENTS.md says code is in `src/`. AGENTS.md stays unedited, so upgrades keep working.
The command adds one open item to `wiki/status.md`: "Code lives in <folders it found>, not
`src/`. Confirm, then record it as a decision." After the owner confirms, the AI writes a
decision entry (scope: whole project). That is where the project's real layout is recorded.

## Git hooks and checks

- `setup-security` never overwrites a different `.git/hooks/pre-commit` (checked). Adoption does
  not install hooks by itself. If the project has its own hook or uses `core.hooksPath`
  (husky, pre-commit framework), the preview says so and the owner decides how to chain them.
- The secret check looks only at staged files (checked), so existing files don't block anything
  at once. But the next edit of a file holding a test key would be blocked. So the preview runs
  the same pattern over the whole project, **report only**, so the owner knows in advance.
- The guards only act on `wiki/`, `raw/`, `rules/`, `skills/` and `.env` (checked). That is why
  those folders must be new. One change the owner should know about: AI tools can no longer
  edit `.env` (a kit rule). The preview says so.

## After `--apply`

1. Placeholders are filled (name, type, owner, date). `kit_version` = the current kit.
2. `wiki/log.md` gets `## [date] setup | Project adopted into starter kit | scripts/adopt-project`.
3. `wiki/status.md` lists the open items: code location, hooks, `.gitignore`, first wiki notes.
4. `scripts/lint` and `scripts/doctor` run. If either fails, the command says "not finished".
   The project counts as a kit project only when both pass.
5. The owner runs the project's own tests or build on the branch. If anything differs from
   before, the branch is not merged.
6. First notes: the AI reads the project's README and docs and writes summaries to
   `wiki/topics/` that link to the original files. Originals are not copied into `raw/`.
7. Merge only by the owner.

## Later upgrades

checked, **not tested**: `upgrade-project` only works on kit paths. A file the project owns at
a kit path is never replaced (it gets `.kit-new`). A file is removed only when it is identical
to the kit's old copy. Memory pages are never replaced. So an adopted project upgrades like any
other. A test must confirm this before the command is called done.

## Tests (required before "done")

- Project with code at the root, `package.json`, its own `scripts/build`: adopted; code files
  byte-for-byte the same; `lint` and `doctor` pass.
- Each reserved conflict (`config.yaml`, `CLAUDE.md`, `raw/`, `rules/`, `.claude/settings.json`):
  stops, writes nothing, lists the options.
- Uncommitted changes, no git, already a kit project: refuses.
- Preview without `--apply` writes nothing (whole-tree checksum before and after).
- `.gitignore`: security block appended once; running it twice does not add it again.
- Adopted project, then `upgrade-project` to a newer kit: passes the guard, project files untouched.
- Windows (Git Bash) and Linux, like the other smoke tests.

## Open questions for the owner

1. A kit script name taken in `scripts/`: stop (safer), or add the kit version under another name?
2. Require git (recommended), or also allow folders without git?
3. Name: `adopt-project`?
4. The first real adoption: on the least risky project, together, before any other.
