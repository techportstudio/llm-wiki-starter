# LLM Wiki Starter Kit (v0.6.3)

Questions? See the [FAQ](FAQ.md). Every folder and file explained: [STRUCTURE.md](STRUCTURE.md). What changed in each version: [CHANGELOG.md](CHANGELOG.md).

## Why use this kit

The kit helps your AI work on a project the way a long-term teammate would.

* **It remembers between chats.** The AI writes what it learns into `wiki/`, so a new session picks up where the last one stopped. You don't have to explain the project again.
* **You can switch models.** Claude, Gemini or another AI reads the same `AGENTS.md` and wiki, and `handoff.md` says what is left to do.
* **Facts stay traceable.** Each claim links back to its source in `raw/`, so you can check where it came from.
* **Projects stay separate.** One client's style or code doesn't leak into another project.
* **It's safer.** Keys stay in `.env`, and the AI must ask before deleting, deploying, spending money, committing, pushing or recording a decision.
* **Every project starts the same way.** One command gives you the same clean setup each time.

## How the LLM Wiki Starter Kit helps your project

### What the kit does for your project

Without the kit, every AI session starts from zero, notes end up scattered, and lessons
from one project are lost to the next. The kit gives each project a fixed structure and a
routine, so the AI behaves like a teammate who keeps notes:

| Problem without the kit | What the kit provides | Where |
|---|---|---|
| Each new chat forgets the project | Memory loaded at session start; handoff rewritten at the end | `wiki/handoff.md`, `wiki/tasks.md`, `wiki/log.md`, session hooks |
| Switching AI tools or computers loses context | One entry file every tool reads (`AGENTS.md`, leading to the memory guide and the project overview), plus plain-text memory in Git | `AGENTS.md` (Claude, Codex, Gemini) |
| AI answers can't be traced back to a source | Sources numbered and summarized; claims link to them | `raw/`, `wiki/sources.md`, `wiki/sources/` |
| Knowledge piles up as loose notes | A wiki the AI maintains, with an index and topic pages | `wiki/index.md`, `wiki/topics/` |
| Decisions and lessons are forgotten | Dedicated pages, written while you work. The AI shows a detailed draft (decision, scope, what it applies to and what it doesn't, your words) and records it only after you confirm, so a one-off remark never becomes a project-wide rule | `wiki/decisions.md`, `wiki/lessons.md` |
| Keys or private files leak | Git-ignored secrets, a pre-commit scan (installed automatically with `new-project --git`, with a reminder if it's missing), a private raw folder | `.gitignore`, `wiki-system/scripts/setup-security`, `raw/private/` |
| The AI deletes, deploys, spends, commits or pushes without asking | Hard-stop rules and protected files | `wiki-system/`, `rules/` |
| Unknown or unreviewed skills run in your tools | Only your own and reviewed skills are loaded, in Claude Code, Codex and Gemini | `skills/`, `wiki-system/scripts/sync-skills` |
| Lessons stay stuck in one project | Lessons that could help elsewhere are marked `shareable: yes` in plain Markdown. The project never sends anything; a tool of your choice can read them from outside, read-only | `wiki/lessons.md` |
| Every project starts differently | One command creates the same setup every time | `scripts/new-project` |

### Folder architecture

Every project created from this kit has the same layout. The numbers show which workflow
steps (below) use each part. The main parts are shown here; [STRUCTURE.md](STRUCTURE.md)
lists every folder and file, with who writes each one.

Three zones never mix:
- **`wiki-system/`: the wiki system (kit files).** Its rules (`WIKI.md`), memory safety,
  prompts, templates, its own skills and its scripts. The same in every project; only a kit
  upgrade changes it, AI tools may not edit it, and nothing about the project is written there.
- **The project's own files:** a short `AGENTS.md`, `rules/`, `skills/`, the code. Created
  once from starters, then the project's alone; upgrades never touch them. They decide
  architecture, code, design, style, workflow and git practice.
- **The memory:** `wiki/` and `raw/`. The project's data, kept by the wiki system's rules.
  `wiki/overview.md` is the project at a glance (what it is, stack, where code, images and
  files live, how to run it), the overview page of Karpathy's pattern. It holds only the
  current state, under 60 lines: old lines are overwritten, so it never slows the AI down.

```text
project-name/
├── AGENTS.md              Entry file: points to the memory guide and the overview, key rules  [1]
├── CLAUDE.md, GEMINI.md   Import AGENTS.md, wiki-system/WIKI.md, wiki/overview.md (automatic)
├── config.yaml            Settings: name, type, owner, kit version
├── raw/                   Source originals (PDFs, notes); never edited        [2]
│   └── private/           Private sources; git-ignored
├── src/                   The project's code                                  [2]
├── output/                Deliverables waiting for owner review
├── wiki/                  The project's memory
│   ├── overview.md        The project at a glance: stack, where things live, how to run it  [1]
│   ├── handoff.md         Where things stand: done, pending, risks            [1] [4]
│   ├── tasks.md           Work items                                          [1] [3]
│   ├── log.md             Dated history, newest at the bottom                 [1] [4]
│   ├── index.md           Map of all wiki pages                               [1]
│   ├── status.md          Decisions waiting for the owner
│   ├── decisions.md       Decisions made in this project                      [3]
│   ├── lessons.md         Lessons learned in this project                     [3]
│   ├── catalog.md         Reusable components and scripts                     [3]
│   ├── sources.md         Source index (SRC-0001, ...)                        [2]
│   ├── sources/           One summary per source                              [2]
│   ├── topics/            Synthesized topic pages                             [2]
│   ├── archive/           Old log entries and done tasks, with summaries
│   └── proposals/         Proposed changes to rules/ and skills/
├── rules/, skills/        The project's own rules and skills; changed only through a proposal
├── .claude/skills/        Copies of approved skills for Claude Code (wiki-system/scripts/sync-skills)
├── .agents/skills/        Copies of approved skills for Codex and Gemini CLI
└── wiki-system/           The wiki system (kit files, never edited in the project)  [1]
    ├── WIKI.md            The memory guide: reading order, memory rules, workflows
    ├── safety.md, style.md  Memory safety; how wiki pages are written
    ├── prompts/, templates/, skills/  Ingest, query, lint, handoff; page templates; ingest skill
    └── scripts/           doctor, search, task, lint, cleanup, hooks, ...
```

### Workflow

```mermaid
flowchart TD
  subgraph P["Inside the project (daily work)"]
    S1["1. Session starts<br/>handoff, tasks, log loaded"] --> S2["2. Work<br/>code to src/, sources to raw/ and wiki/"]
    S2 --> S3["3. Record<br/>tasks, decisions, lessons, catalog"]
    S3 --> S4["4. Finish<br/>handoff rewritten, log entry"]
    S4 --> C["AI asks, owner approves<br/>commit and push"]
    C -. next day .-> S1
  end
```

| Step | Who | What happens | Files |
|---|---|---|---|
| 1. Session starts | Automatic | The AI reads `AGENTS.md`, then `wiki-system/WIKI.md` (how the memory works) and `wiki/overview.md` (the project at a glance). Claude Code loads the last handoff, open tasks, pending decisions and recent log. | `AGENTS.md`, `wiki/handoff.md`, `wiki/tasks.md`, `wiki/log.md`, `wiki/index.md` |
| 2. Work | AI | Code goes where `wiki/overview.md` says (`src/` by default). A new source goes to `raw/`, gets an ID, a summary in `wiki/sources/`, and updates to `wiki/topics/`. Originals in `raw/` never change. | `src/`, `raw/`, `wiki/sources.md`, `wiki/sources/`, `wiki/topics/` |
| 3. Record | AI | Tasks, decisions, lessons and reusable components are written down. If the handoff goes stale, Claude Code reminds the AI to update it (at most every 30 minutes). | `wiki/tasks.md`, `wiki/decisions.md`, `wiki/lessons.md`, `wiki/catalog.md` |
| 4. Finish | AI, then owner | The handoff is rewritten and a log entry is added. The AI shows what changed and commits or pushes only after the owner says yes. If a session ends without a handoff, the next one completes it first. | `wiki/handoff.md`, `wiki/log.md` |

All four steps stay inside the project. The project is self-contained: it has no built-in
link to any outside knowledge base, sends nothing out, and nothing is synced into it. A
separate tool can still read its wiki from outside (read-only) if you choose to connect one.

To continue on another computer or in another AI tool (Codex, Gemini), push the project to
its own private repository, clone it there, and open it: `AGENTS.md` points every tool to
the handoff first.

## Requirements
Bash and Python 3.8+ on macOS, Linux, WSL or Git Bash on Windows. If `python3` is not found on
Windows, run scripts as `wiki-system/scripts/py wiki-system/scripts/<name>`; the Claude Code hooks already go through
`wiki-system/scripts/py`, which picks `python3`, `python` or `py -3`.

## About this folder
This folder is both the kit and a blank project template. Placeholders like
`{{PROJECT_NAME}}` are filled in when you create a project.

## Create a project (never prompts)
```bash
./scripts/new-project --name "ecommerce-api" --type "backend-service" \
  --owner "DevOps Team" --non-interactive
# positional form:  ./scripts/new-project ecommerce-api backend-service "DevOps Team"
# env form:         PROJECT_NAME=x PROJECT_TYPE=y OWNER_NAME=z ./scripts/new-project
# no arguments:     creates my-new-project (general-software, "System Owner")
```
Run from the kit folder, the project is created next to the kit (`../<name>`); run from
anywhere else, it goes in the current folder. Extra flags: `--dest DIR`, `--git` (runs
`git init`, no commit). It refuses to write into a non-empty folder instead of asking.
Secret files (`.env*` except `.env.example`, keys, certificates, credentials JSON) are
never copied. The kit's top-level `scripts/` (new-project, upgrade-project, adopt-project)
stays in the kit; the project's tools are in `wiki-system/scripts/`.

## Scripts
Kit-only (top-level `scripts/` of the kit): `new-project`, `upgrade-project`, `adopt-project`.
In every project: `wiki-system/scripts/<name>`, for example `wiki-system/scripts/doctor`.

| Script | What it does | Writes files? |
|---|---|---|
| `new-project` | Copies the kit, fills placeholders, syncs skills | Only the new folder |
| `upgrade-project` | Kit only: brings an existing project up to this kit version; edited files are never overwritten | Only with `--apply` |
| `adopt-project` | Kit only: gives a project started without the kit the kit's memory and rules; its own files are never changed | Only with `--apply` |
| `setup-security` | Tests ignore rules, scans for key patterns, reports controls | Only with `--install-pre-commit` |
| `lint` | Wiki health report, including the format of decisions, lessons, tasks, log, catalog, sources and proposals | Only `--archive-log --apply` |
| `build-index` | Rebuilds the catalog in `wiki/index.md`: each page with a one-line summary, date and source count, grouped by type | Only with `--apply` |
| `cleanup` | Monthly: archives old log entries and done tasks, stale flags, secrets check, index | Only with `--apply` |
| `digest` | Recent log, open proposals, pending decisions | No |
| `sync-skills` | Makes approved skills load in Claude Code, Codex and Gemini | `.claude/skills/`, `.agents/skills/` |
| `py` | Runs a Python script with whichever Python 3 is installed (Windows-safe) | No |
| `task` | Add, finish, list and archive work items in `wiki/tasks.md`; `--by` records the AI tool | `wiki/tasks.md` |
| `search` | Ranked search of the wiki | No |
| `doctor` | One health check: setup, hooks, skills, cleanup, lint, secrets | No |
| `hooks/session-memory` | Claude Code hooks: load memory and reminders at start, sync skills, keep the handoff current | `.claude/state/`, skill copies |
| `hooks/protect-paths` | Claude Code hook (on): blocks edits to protected files and edits that remove wiki entries | No |
| `hooks/pre-commit`, `hooks/wiki-guard` | Git commit check: secrets, and nothing in the memory deleted | No |

## Session memory (automatic in Claude Code)
Every project ships `.claude/settings.json` with three hooks:
- **Start:** before you type anything, the agent gets the last handoff, open tasks, pending
  decisions and recent log, plus reminders: a newer kit, a monthly cleanup that is due, archive summaries still pending. Approved skills are re-synced at the same time.
- **While working:** when files changed since `wiki/handoff.md` was last updated, the agent
  is asked once to update it (at most every 30 minutes; `session.handoff_reminder_minutes`
  in `config.yaml`, 0 turns it off).
- **End:** if the session closes with an out-of-date handoff, the next session is told
  which files changed and updates it first.
- **Monthly upkeep:** when `wiki-system/scripts/cleanup` hasn't run for 30 days, the session starts with a
  reminder. `--apply` (after your OK) moves log entries and done tasks older than 30 days to
  `wiki/archive/` (nothing is deleted), and the agent then writes a short summary at the top
  of each archive file. Task IDs keep counting across archives.

The handoff is plain Markdown, so Codex, Gemini or a local model can continue from it;
`AGENTS.md` tells every tool to read it first. Hooks write only to `.claude/state/`
(git-ignored) and, through `sync-skills`, to the skill copies; the agent writes the wiki.

## Upgrading an existing project
Projects don't change when the kit does. To bring one up to date, pull the kit, then from
the kit folder:
```bash
git pull
scripts/upgrade-project ../my-project          # preview: lists what would change
scripts/upgrade-project ../my-project --apply  # do it, after you agree
```
For each kit file it compares the project's copy with the kit version the project started
from (found in the kit's Git history):
- missing → added; never edited by you → replaced with the new version (memory pages in `wiki/` never: they get `.kit-new`);
- edited by you → kept, and the new version is saved next to it as `<file>.kit-new` to merge;
- removed from the kit and never edited by you → removed (backed up first); edited → kept and listed;
- your code (`src/`), sources (`raw/`), outputs and wiki content you wrote are never touched;
- since 0.6.0 the project's own files (`AGENTS.md`, `CLAUDE.md`, `GEMINI.md`, `README.md`,
  `rules/`, the skills READMEs, `.gitignore`) are never touched either; only `wiki-system/`
  and the memory templates follow the kit.

**Moving a project to 0.6.0** (from any older kit) is the same command. The kit's files move
into `wiki-system/` (old copies removed only if unedited, always backed up). `AGENTS.md`,
`rules/owner-rules.md` and `rules/style.md` get the new project versions; any line the
project had added is kept at the end under "Kept from the old ..." for you to place. The
kit's hook paths in `.claude/settings.json` and the kit's `.git/hooks/pre-commit` are moved
to `wiki-system/scripts/`. In memory pages only the kit's own lines get the new paths.

Replaced and removed files are backed up to `.kit-backup/<date>/`, retired `config.yaml` sections are removed, `config.yaml` gets the new
`kit_version`, skills are re-synced and `wiki/log.md` records the upgrade. Once a project
has been created or upgraded with 0.4.5 or later, each Claude Code session tells you when a
newer kit is available, and reminds you about `.kit-new` files still to merge
(`wiki-system/scripts/doctor` shows both). Commit the project first so the upgrade is easy to review.
A kit without its Git history (downloaded as a ZIP, or a repo made with GitHub's "Use this
template" button) can't tell edited files from unedited ones, so every file that differs is
kept as `.kit-new` instead of replaced. Clone the kit with `git clone` to avoid that.

## Bringing in a project started without the kit
For a project that already exists (its own code, structure and history), from the kit folder:
```bash
scripts/adopt-project ../my-app --owner "Your Name"          # preview: what would be added
scripts/adopt-project ../my-app --owner "Your Name" --apply  # do it, after you agree
```
- **Your files stay as they are.** Only new files are added: `AGENTS.md`, `config.yaml`, `wiki-system/`, `wiki/`, `rules/`, `raw/`, `skills/`. Nothing is changed, moved,
  overwritten or deleted. The code stays where it is (no `src/`). `README.md` and
  `.gitattributes` are not touched. `.gitignore` gets one marked block of security lines only.
- **All or nothing.** If the project already has `wiki-system/`, `wiki/`, `raw/`, `rules/`,
  `skills/`, `config.yaml`, `AGENTS.md`, `CLAUDE.md`, `GEMINI.md` or `.claude/settings.json`,
  nothing is written. You get the list and your options. A project's own `scripts/` folder
  is fine (the kit's tools are in `wiki-system/scripts/`). `wiki/overview.md` records the
  code folders found.
- **Easy to undo.** With git, uncommitted changes are refused and everything is one commit on
  a new branch, `kit-adopt`; delete the branch to undo. Without git, the added files are
  listed in `.kit-adopt-added.txt`. The commit checks need git, so `git init` first if you can.
- **Afterwards** `wiki/status.md` lists what to confirm (where the code lives, git hooks),
  `wiki-system/scripts/lint` runs, and you run the project's own tests or build before merging the branch.
  `config.yaml` records `adopted:`, so later upgrades also leave `README.md`, `.gitignore` and
  `.gitattributes` alone. Start with your least risky project.

## Skills in every AI tool
Put skills in `skills/own/<name>/SKILL.md` (your own) or `skills/github/<name>/SKILL.md`
(downloaded; add a row to `skills/github/README.md` and fill in "Reviewed by" once you've read
it). `wiki-system/scripts/sync-skills` copies every approved skill to the folders each tool loads from:

| Tool | Loads skills from |
|---|---|
| Claude Code | `.claude/skills/` |
| Codex CLI | `.agents/skills/` |
| Gemini CLI | `.agents/skills/` (alias of `.gemini/skills/`) |

It runs when a project is created and at every Claude Code session start, and `wiki-system/scripts/doctor`
warns when the copies are out of date. Run it yourself after adding a skill if you start
in Codex or Gemini. The copies are committed, so a clone on another computer has them already.
Unreviewed downloaded skills are never copied, and folders in those locations that the kit
did not create are left alone.

## Tests
`tests/smoke.sh` creates a project in a temporary folder and runs every script: hooks,
path protection, cleanup, skill sync, an upgrade from v0.4.6 that must remove the old inbox
link without losing the owner's files, an upgrade from v0.5.2 into the 0.6.0 layout that must
keep the project's own lines and pass the commit guard, an upgrade from v0.3.0 that must keep
the owner's edits, and adopting projects with and without git. GitHub runs it on Linux, macOS and Windows for every pull request and every
push to `main` (`.github/workflows/test.yml`); a red mark means don't merge yet. Run it
yourself with `bash tests/smoke.sh`. Neither folder is copied into projects.

## Policy versus enforced
See `rules/controls.md`. Most protections are written policy: rules in `wiki-system/` and
the project's `rules/` that the AI follows, such as asking before deleting, committing, pushing or recording
a decision. They are not technical blocks, though your AI tool's permission settings can
enforce them. Enforced by scripts out of the box:
- `sync-skills` never loads an unreviewed downloaded skill.
- `.gitignore` keeps `.env`, keys and `raw/private/` out of Git (`setup-security` tests it).
- **Nothing in the project's memory is deleted** (since 0.5.1). The pre-commit check
  (installed by `new-project --git`, or `wiki-system/scripts/setup-security --install-pre-commit`) runs
  `wiki-system/scripts/hooks/wiki-guard`. It blocks any commit that deletes a wiki page, a decision,
  lesson, task, source or log entry, or changes a file in `raw/`, from any AI tool or person.
  Moving entries into `wiki/archive/` with `wiki-system/scripts/cleanup` is fine. Only the owner can
  override it, with `WIKI_GUARD_OWNER_OK=1 git commit`.
- In Claude Code, the path-protection hook is on by default (`.claude/settings.json`). It
  blocks edits to `rules/`, `skills/`, `raw/` and `.env`, and edits that remove wiki entries.
  It also blocks `--no-verify`, the owner override, and `rm` in `wiki/` or `raw/`.
  Codex and Gemini have no such hook: there the commit guard and the rules apply.

**Who did what.** Every entry the AI adds says which tool and model wrote it
(`By: Codex (gpt-5), 2026-12-09`), and every change adds a `Changed:` line instead of
overwriting. Log headings and commit messages carry the tool too (`AI-Tool:`), so in a project
you work on with Claude, Codex and Gemini you can see who did what. `wiki-system/scripts/lint` warns when
this is missing. The AI reports its own name: it is a statement, and Git history is the check.

The session memory hooks are on by default; they load and remind. The `lnk` approval hooks named in the original
spec are not included.
