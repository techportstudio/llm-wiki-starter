# LLM Wiki Starter Kit (v0.4.7)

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
| Switching AI tools or computers loses context | One rulebook every tool reads, plus plain-text memory in Git | `AGENTS.md` (Claude, Codex, Gemini) |
| AI answers can't be traced back to a source | Sources numbered and summarized; claims link to them | `raw/`, `wiki/sources.md`, `wiki/sources/` |
| Knowledge piles up as loose notes | A wiki the AI maintains, with an index and topic pages | `wiki/index.md`, `wiki/topics/` |
| Decisions and lessons are forgotten | Dedicated pages, written while you work. The AI shows a detailed draft (decision, scope, what it applies to and what it doesn't, your words) and records it only after you confirm, so a one-off remark never becomes a project-wide rule | `wiki/decisions.md`, `wiki/lessons.md` |
| Keys or private files leak | Git-ignored secrets, a pre-commit scan (installed automatically with `new-project --git`, with a reminder if it's missing), a private raw folder | `.gitignore`, `scripts/setup-security`, `raw/private/` |
| The AI deletes, deploys, spends, commits or pushes without asking | Hard-stop rules and protected files | `AGENTS.md`, `rules/` |
| Unknown or unreviewed skills run in your tools | Only your own and reviewed skills are loaded, in Claude Code, Codex and Gemini | `skills/`, `scripts/sync-skills` |
| Lessons stay stuck in one project | Reviewed drafts (lessons, tools, reusable code, sources) sent to your Second Brain, ready for the next project | `wiki/proposals/`, `scripts/send-upward` |
| Every project starts differently | One command creates the same setup every time | `scripts/new-project` |

### Folder architecture

Every project created from this kit has the same layout. The numbers show which workflow
steps (below) use each part. The main parts are shown here; [STRUCTURE.md](STRUCTURE.md)
lists every folder and file, with who writes each one.

```text
project-name/
├── AGENTS.md              Main rulebook; every AI reads it first            [1]
├── CLAUDE.md, GEMINI.md   One-line pointers to AGENTS.md
├── config.yaml            Settings: name, type, Second Brain inbox path      [5]
├── raw/                   Source originals (PDFs, notes); never edited        [2]
│   └── private/           Private sources; git-ignored
├── src/                   The project's code                                  [2]
├── output/                Deliverables waiting for owner review
├── wiki/                  The project's memory
│   ├── handoff.md         Where things stand: done, pending, risks            [1] [4]
│   ├── tasks.md           Work items                                          [1] [3]
│   ├── log.md             Dated history, newest at the bottom                 [1] [4]
│   ├── index.md           Map of all wiki pages                               [1]
│   ├── status.md          Decisions waiting for the owner                     [5]
│   ├── decisions.md       Decisions made in this project                      [3]
│   ├── lessons.md         Lessons learned in this project                     [3] [6]
│   ├── catalog.md         Reusable components and scripts                     [3]
│   ├── sources.md         Source index (SRC-0001, ...)                        [2]
│   ├── sources/           One summary per source                              [2]
│   ├── topics/            Synthesized topic pages                             [2]
│   ├── archive/           Old log entries and done tasks, with summaries
│   └── proposals/         Drafts for the Second Brain                         [5] [6] [7]
├── rules/, skills/        Protected: changed only through a proposal
├── .claude/skills/        Copies of approved skills for Claude Code (scripts/sync-skills)
├── .agents/skills/        Copies of approved skills for Codex and Gemini CLI
├── prompts/               Templates for ingest, query, lint, handoff
└── scripts/               doctor, search, task, send-upward, ...              [1] [5] [6] [7]

second-brain/inbox/        Outside the project: the only place anything is sent  [7]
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
  subgraph U["Up to the Second Brain"]
    S5["5. Project registration<br/>draft in wiki/proposals/"] --> R["Owner reviews:<br/>fills TODOs, ticks privacy checklist"]
    S6["6. Lesson draft<br/>scripts/new-lesson"] --> R
    R --> S7["7. scripts/send-upward<br/>checks, then copies"]
  end
  S7 --> I[("second-brain/inbox/")]
  S3 -. reusable lesson .-> S6
```

| Step | Who | What happens | Files |
|---|---|---|---|
| 1. Session starts | Automatic | The AI reads `AGENTS.md`. Claude Code loads the last handoff, open tasks, pending decisions and recent log, and flags unsent drafts. | `AGENTS.md`, `wiki/handoff.md`, `wiki/tasks.md`, `wiki/log.md`, `wiki/index.md` |
| 2. Work | AI | Code goes to `src/`. A new source goes to `raw/`, gets an ID, a summary in `wiki/sources/`, and updates to `wiki/topics/`. Originals in `raw/` never change. | `src/`, `raw/`, `wiki/sources.md`, `wiki/sources/`, `wiki/topics/` |
| 3. Record | AI | Tasks, decisions, lessons and reusable components are written down. If the handoff goes stale, Claude Code reminds the AI to update it (at most every 30 minutes). | `wiki/tasks.md`, `wiki/decisions.md`, `wiki/lessons.md`, `wiki/catalog.md` |
| 4. Finish | AI, then owner | The handoff is rewritten and a log entry is added. The AI shows what changed and commits or pushes only after the owner says yes. If a session ends without a handoff, the next one completes it first. | `wiki/handoff.md`, `wiki/log.md` |
| 5. Project registration | Automatic (once) | `new-project` sets the Second Brain inbox path, marks it in `status.md`, and writes the registration draft. | `config.yaml`, `wiki/status.md`, `wiki/proposals/` |
| 6. Lesson draft | AI and owner | A lesson, tool, reusable component or source useful to other projects becomes a draft (`new-lesson`, `new-entry`). The owner fills the TODOs; only the owner ticks the privacy checklist. | `wiki/proposals/` |
| 7. Send | Owner | `send-upward` refuses drafts with TODOs, unticked boxes or key-like text. A clean draft is copied to the Second Brain inbox and marked "Sent upward". | `wiki/proposals/` → `second-brain/inbox/` |

Steps 1 to 4 stay inside the project. Steps 5 to 7 are the only route out, and nothing
leaves without the owner's review. Code, raw sources and day-to-day memory never leave
the project, and nothing is synced back down from the Second Brain.

To continue on another computer or in another AI tool (Codex, Gemini), push the project to
its own private repository, clone it there, and open it: `AGENTS.md` points every tool to
the handoff first.

## Requirements
Bash and Python 3.8+ on macOS, Linux, WSL or Git Bash on Windows. If `python3` is not found on
Windows, run scripts as `scripts/py scripts/<name>`; the Claude Code hooks already go through
`scripts/py`, which picks `python3`, `python` or `py -3`.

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
never copied, and the project does not get `scripts/new-project` itself.

## Scripts
| Script | What it does | Writes files? |
|---|---|---|
| `new-project` | Copies the kit, fills placeholders, links the Second Brain and drafts the registration | Only the new folder |
| `upgrade-project` | Kit only: brings an existing project up to this kit version; edited files are never overwritten | Only with `--apply` |
| `setup-security` | Tests ignore rules, scans for key patterns, reports controls | Only with `--install-pre-commit` |
| `link-second-brain` | Saves your Second Brain inbox once, for every new project | `~/.llm-wiki/settings` (outside repos) |
| `register-project` | Starts a proposal to add this project to the Second Brain registry | `wiki/proposals/` |
| `new-lesson` | Starts an upward lesson proposal for the Second Brain | `wiki/proposals/` |
| `new-entry` | Starts an upward entry for a tool, reusable code or a source | `wiki/proposals/` |
| `send-upward` | Checks a finished proposal and copies it to the Second Brain inbox | Only the inbox folder |
| `lint` | Wiki health report | Only `--archive-log --apply` |
| `build-index` | Rebuilds page lists in `wiki/index.md` | Only with `--apply` |
| `cleanup` | Monthly: archives old log entries and done tasks, stale flags, secrets check, index | Only with `--apply` |
| `digest` | Recent log, open proposals, pending decisions | No |
| `sync-skills` | Makes approved skills load in Claude Code, Codex and Gemini | `.claude/skills/`, `.agents/skills/` |
| `py` | Runs a Python script with whichever Python 3 is installed (Windows-safe) | No |
| `task` | Add, finish, list and archive work items in `wiki/tasks.md` | `wiki/tasks.md` |
| `search` | Ranked search of the wiki; `--central` adds the Second Brain (read-only) | No |
| `doctor` | One health check: setup, hooks, skills, Second Brain link, cleanup, lint, secrets | No |
| `hooks/session-memory` | Claude Code hooks: load memory and reminders at start, sync skills, keep the handoff current | `.claude/state/`, skill copies |

## Session memory (automatic in Claude Code)
Every project ships `.claude/settings.json` with three hooks:
- **Start:** before you type anything, the agent gets the last handoff, open tasks, pending
  decisions and recent log, plus reminders: unsent Second Brain drafts, a monthly cleanup
  that is due, archive summaries still pending. Approved skills are re-synced at the same time.
- **While working:** when files changed since `wiki/handoff.md` was last updated, the agent
  is asked once to update it (at most every 30 minutes; `session.handoff_reminder_minutes`
  in `config.yaml`, 0 turns it off).
- **End:** if the session closes with an out-of-date handoff, the next session is told
  which files changed and updates it first.
- **Monthly upkeep:** when `scripts/cleanup` hasn't run for 30 days, the session starts with a
  reminder. `--apply` (after your OK) moves log entries and done tasks older than 30 days to
  `wiki/archive/` (nothing is deleted), and the agent then writes a short summary at the top
  of each archive file. Task IDs keep counting across archives.

The handoff is plain Markdown, so Codex, Gemini or a local model can continue from it;
`AGENTS.md` tells every tool to read it first. Hooks write only to `.claude/state/`
(git-ignored) and, through `sync-skills`, to the skill copies; the agent writes the wiki.

## Linking projects to your Second Brain (automatic)
Link once, on each computer:
```bash
scripts/link-second-brain "C:/Users/you/Desktop/second-brain/inbox"
```
The folder is saved in `~/.llm-wiki/settings`, outside every repo, so the public kit
never holds your paths. From then on, every `scripts/new-project`:
1. sets `central_inbox.path` in the new project's `config.yaml`,
2. writes the registration draft in `wiki/proposals/` (name, type and date filled in),
3. notes both in `wiki/log.md` and `wiki/status.md`.

Each Claude Code session then starts with a reminder of anything not sent yet: the
registration, lessons, or a project that is not linked or registered. `scripts/doctor`
shows the same. Use `--inbox DIR` for a different Second Brain, or `--no-link` to skip.
Running `link-second-brain` inside an older project links that project too.

**Sending stays your decision.** Nothing is copied to the Second Brain automatically:
safety rule S9 allows upward sharing only through reviewed proposal files, and a scan
can catch keys but not client names. You (or your agent, when you ask) fill in the TODOs,
you tick the privacy checklist, then one command sends it:
```bash
scripts/new-lesson --title "Chunk size 512 beat 1024 for code search" --target lessons
scripts/new-entry --type tool   --title "UI UX Pro Max for web projects"     # -> wiki/tools.md
scripts/new-entry --type code   --title "Contact form with spam protection"  # -> wiki/components.md
scripts/new-entry --type source --title "Next.js caching guide"              # -> wiki/references.md
scripts/send-upward wiki/proposals/<file>.md
```
`send-upward` refuses files that still have TODOs, unticked boxes or key-like text.
The Second Brain owner then reviews the file in its inbox. Nothing ever syncs down.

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
- missing → added; never edited by you → replaced with the new version;
- edited by you → kept, and the new version is saved next to it as `<file>.kit-new` to merge;
- your code (`src/`), sources (`raw/`), outputs and wiki content you wrote are never touched.

Replaced files are backed up to `.kit-backup/<date>/`, `config.yaml` gets the new
`kit_version`, skills are re-synced and `wiki/log.md` records the upgrade. Once a project
has been created or upgraded with 0.4.5 or later, each Claude Code session tells you when a
newer kit is available, and reminds you about `.kit-new` files still to merge
(`scripts/doctor` shows both). Commit the project first so the upgrade is easy to review.
A kit without its Git history (downloaded as a ZIP, or a repo made with GitHub's "Use this
template" button) can't tell edited files from unedited ones, so every file that differs is
kept as `.kit-new` instead of replaced. Clone the kit with `git clone` to avoid that.

## Skills in every AI tool
Put skills in `skills/own/<name>/SKILL.md` (your own) or `skills/github/<name>/SKILL.md`
(downloaded; add a row to `skills/github/README.md` and fill in "Reviewed by" once you've read
it). `scripts/sync-skills` copies every approved skill to the folders each tool loads from:

| Tool | Loads skills from |
|---|---|
| Claude Code | `.claude/skills/` |
| Codex CLI | `.agents/skills/` |
| Gemini CLI | `.agents/skills/` (alias of `.gemini/skills/`) |

It runs when a project is created and at every Claude Code session start, and `scripts/doctor`
warns when the copies are out of date. Run it yourself after adding a skill if you start
in Codex or Gemini. The copies are committed, so a clone on another computer has them already.
Unreviewed downloaded skills are never copied, and folders in those locations that the kit
did not create are left alone.

## Tests
`tests/smoke.sh` creates a linked project in a temporary folder and runs every script: hooks,
path protection, send-upward, cleanup, skill sync, and an upgrade from v0.3.0 that must keep
the owner's edits. GitHub runs it on Linux, macOS and Windows for every pull request and every
push to `main` (`.github/workflows/test.yml`); a red mark means don't merge yet. Run it
yourself with `bash tests/smoke.sh`. Neither folder is copied into projects.

## Policy versus enforced
See `rules/controls.md`. Most protections are written policy: rules in `AGENTS.md` and
`rules/` that the AI follows, such as asking before deleting, committing, pushing or recording
a decision. They are not technical blocks, though your AI tool's permission settings can
enforce them. Enforced by scripts out of the box:
- `send-upward` refuses drafts with TODOs, unticked privacy boxes or key-like text.
- `sync-skills` never loads an unreviewed downloaded skill.
- `.gitignore` keeps `.env`, keys and `raw/private/` out of Git (`setup-security` tests it).

Shipped but not installed until you choose: the pre-commit secret check
(`scripts/setup-security --install-pre-commit`) and the Claude Code path-protection hook
(`examples/claude-settings.example.json`). The session memory hooks are on by default; they
load and remind, they do not protect anything. The `lnk` approval hooks named in the original
spec are not included.
