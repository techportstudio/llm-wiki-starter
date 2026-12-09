# Project structure

| | Folders | Files | Size |
|---|---|---|---|
| A new project made with the kit | 29 | 66 | about 105 KB |
| The template (this kit repository) | 29 | 73 | about 245 KB |

Files by type:

| Type | New project | Template (kit repository) |
|---|---|---|
| Markdown pages (`.md`) | 41 | 46 |
| Scripts (`wiki-system/scripts/`, including 4 hooks; the kit also has 3 in `scripts/`) | 14 | 17 |
| Test script (`tests/`) | 0 | 1 |
| Settings (`.json`) | 1 | 1 |
| Settings (`.yaml`, `.yml`) | 1 | 2 |
| Git and setup files (`.gitignore`, `.gitattributes`, `.env.example`) | 3 | 3 |
| Placeholders that keep empty folders and mark skill copies (`.gitkeep`, `.from-kit`) | 6 | 3 |
| **Total** | **66** | **73** |

All plain text: no images or large files. Counted for kit version 0.6.0; a project grows only
with what you add.

Every folder and file in a project created with `scripts/new-project`, and what each one is
for. For how they work together, see the workflow in the [README](README.md); for common
questions, the [FAQ](FAQ.md).

**Who writes it:** **AI** means the agent keeps it up to date while you work; each entry records which AI tool and model wrote it (`By:`), and nothing is deleted. **You** means it is
yours to edit. **Protected** means it changes only through a proposal you approve. **Script**
means a script creates or updates it. Most folders also contain a short `README.md` that
explains the folder; those aren't listed separately.

## Workflow: how the folders work together

```mermaid
flowchart TD
  subgraph A["1. Setup (once per project)"]
    NP["scripts/new-project"] --> CFG["config.yaml, AGENTS.md, rules/"]
    NP --> SK["skills/ copied to .claude/skills/ and .agents/skills/"]
  end
  subgraph B["2. Every session"]
    START["Session start: AGENTS.md, then wiki/handoff.md, tasks.md, index.md, log.md"] --> WORK
    WORK["Work"] --> RAW["raw/: sources in<br/>wiki/sources/, sources.md, topics/: summaries"]
    WORK --> SRC["src/: code and assets<br/>output/: deliverables for review"]
    WORK --> REC["wiki/tasks.md, decisions.md (after your OK),<br/>lessons.md, catalog.md"]
    REC --> END["Session end: wiki/handoff.md rewritten, wiki/log.md entry<br/>commit and push after your OK"]
    END -. next session .-> START
  end
  subgraph C["3. Upkeep"]
    CLEAN["wiki-system/scripts/cleanup (monthly): wiki/archive/"]
    DOC["wiki-system/scripts/doctor: health check"]
    UP["kit scripts/upgrade-project: newer kit version"]
  end
  CFG --> START
```

### Every folder, with the steps that use it

Step numbers: **1** Setup · **2** Session start · **3** Work · **4** Record · **5** Session end ·
**6** Upkeep · **R** Rules, always apply · **S** Optional slot.

```text
project-name/
├── AGENTS.md                Entry file: points to WIKI.md and the overview, key rules  [1] [2] [R]
├── CLAUDE.md, GEMINI.md     Load AGENTS.md, wiki-system/WIKI.md, wiki/overview.md for Claude, Gemini  [2]
├── README.md                The project's own short README                     [1]
├── config.yaml              Name, type, owner, kit version                     [1] [6]
├── .env.example             Key names only; real keys go in .env               [1] [R]
├── .gitignore               Keeps .env, keys, raw/private/ out of Git          [5] [R]
├── .gitattributes           Same line endings on every computer                [5]
├── raw/                     Sources in: briefs, PDFs, notes; never edited      [3]
│   └── private/             Private sources; never committed                   [3] [R]
├── src/                     Code and the files it uses (logo, images)          [3] [5]
├── output/                  Deliverables waiting for your review               [3]
├── wiki/                    The project's memory
│   ├── overview.md          The project at a glance: stack, where things live  [1] [2]
│   ├── handoff.md           Where things stand                                 [2] [5]
│   ├── tasks.md             Work items                                         [2] [4] [6]
│   ├── log.md               Dated history                                      [2] [5] [6]
│   ├── index.md             Map of all wiki pages                              [2] [3]
│   ├── status.md            Decisions still waiting for you                    [1] [2]
│   ├── decisions.md         Decisions, written after your OK                   [4]
│   ├── lessons.md           Lessons learned; neutral ones marked shareable     [4]
│   ├── catalog.md           Reusable components and scripts                    [4]
│   ├── sources.md           Index of sources (SRC-0001, ...)                   [3]
│   ├── sources/             One summary per source                             [3]
│   ├── topics/              Topic pages built from the sources                 [3]
│   ├── archive/             Old log entries and done tasks, summarized         [6]
│   └── proposals/           Proposed changes to rules/ and skills/             [R]
├── rules/                   The project's own rules (protected)                [R]
│   ├── owner-rules.md       What needs your OK; your project rules             [R]
│   ├── security.md          S1, S5 to S8: secrets in code, packages, git, release  [R]
│   ├── controls.md          Enforced by scripts or policy only                 [R] [6]
│   ├── incident.md          If a key leaks                                     [R]
│   └── style.md             This project's voice and conventions               [3] [R]
├── skills/                  The project's own recipes (protected)
│   ├── own/                 Your skills                                        [1] [3]
│   └── github/              Downloaded skills and their review table           [1] [3] [R]
├── .claude/
│   ├── settings.json        Claude Code hooks: memory, reminders               [2] [5]
│   └── skills/              Skill copies for Claude Code                       [1] [2]
├── .agents/skills/          Skill copies for Codex and Gemini                  [1] [2]
├── engines/                 Empty slot: output engines (video, PDF)            [S]
├── providers/               Empty slot: external services; needs your OK       [S] [R]
├── examples/                Slot for inactive configuration examples           [S]
└── wiki-system/             The wiki system: kit files, never edited here      [R]
    ├── WIKI.md              The memory guide: reading order, rules, workflows  [2] [R]
    ├── safety.md            S2, S3, S4, S9, no deleting memory                 [R]
    ├── style.md             How wiki pages are written
    ├── prompts/             Ready prompts: ingest, query, lint, handoff        [3] [5] [6]
    ├── templates/           Templates for source and topic pages               [3]
    ├── skills/              The system's own skills (ingest-source)            [1] [3]
    └── scripts/
        ├── task, search                                                        [3] [4]
        ├── doctor, lint, build-index, digest, cleanup, setup-security          [6]
        ├── sync-skills                                                         [1] [2]
        ├── py               Runs Python scripts on any OS
        └── hooks/           session-memory [2] [5], pre-commit + wiki-guard [5] [R], protect-paths [R]

```

| Step | What happens |
|---|---|
| 1. Setup | `new-project` fills `config.yaml` and the placeholders, copies `rules/` and `skills/` and syncs skills |
| 2. Session start | The AI reads `AGENTS.md`, then `wiki-system/WIKI.md` and `wiki/overview.md`, the handoff, open tasks, the index and the recent log; Claude Code hooks also show reminders |
| 3. Work | Sources go into `raw/` and are summarized in `wiki/sources/` and `wiki/topics/`; code goes where `wiki/overview.md` says (`src/` by default); deliverables in `output/` |
| 4. Record | Tasks, lessons and reusable components are written down; decisions only after your OK |
| 5. Session end | The handoff is rewritten and the log gets an entry; commit and push after your OK |
| 6. Upkeep | Monthly cleanup to `wiki/archive/`, health checks with `doctor`, kit upgrades with `upgrade-project` |
| R. Rules | `wiki-system/` governs the memory; `AGENTS.md` and `rules/` govern everything else in the project |
| S. Slots | `engines/`, `providers/` and `examples/` stay inactive until you add or enable something |

## Top level

| Path | What it is | Who writes it |
|---|---|---|
| `AGENTS.md` | The entry file. Every AI tool reads it first: it sends the AI to `wiki-system/WIKI.md` (how the memory works) and `wiki/overview.md` (the project at a glance), repeats the key memory rules, and states the scope | You, protected |
| `wiki-system/` | The wiki system: its rulebook, memory safety, prompts, templates, skill and scripts. Same in every project; only a kit upgrade changes it; AI tools are blocked from editing it | Kit |
| `CLAUDE.md`, `GEMINI.md` | Import `AGENTS.md`, `wiki-system/WIKI.md` and `wiki/overview.md` with `@` lines, so Claude Code and Gemini CLI load both automatically (Codex reads `AGENTS.md` itself, which sends it to `WIKI.md`) | You |
| `README.md` | The project's own short README | You |
| `config.yaml` | Project name, type, owner, kit version and settings | Script, you |
| `.env.example` | Key **names** only. Copy it to `.env` for the real values; `.env` is never committed | You |
| `.gitignore` | Keeps `.env`, key files, `raw/private/` and caches out of Git | Kit |
| `.gitattributes` | Unix line endings on every computer | Kit |

## Your material

| Path | What it is | Who writes it |
|---|---|---|
| `raw/` | Sources to read and learn from: briefs, brand guides, PDFs, notes, screenshots. Never edited | You add, AI reads |
| `raw/private/` | Private sources. Never committed to Git | You |
| `src/` | The project's code, plus the files it uses (logo, images, fonts) | You, AI |
| `output/` | Finished deliverables waiting for your review. Nothing is sent or published without your OK | AI |

## Memory: `wiki/`

| Path | What it is | Who writes it |
|---|---|---|
| `wiki/handoff.md` | Where things stand: done, pending, risks, files touched. Rewritten each session | AI |
| `wiki/tasks.md` | Work items (`T-001`, ...), open and done | AI, `wiki-system/scripts/task` |
| `wiki/log.md` | Dated history, newest at the bottom; each heading ends with the AI tool and model | AI |
| `wiki/overview.md` | The project at a glance (the overview page of Karpathy's pattern): what it is, stack, architecture, where code, images and files live, how to run and deploy. A short map of the current state, under 60 lines: outdated lines are overwritten, never piled up (history is in git and the log) | AI |
| `wiki/index.md` | Catalog of every wiki page: link, one-line summary, date, source count, grouped by type (entities, concepts, comparisons...). The AI starts here to find things | AI, `wiki-system/scripts/build-index` |
| `wiki/status.md` | Decisions still waiting for you (scope, privacy, retention, ...) | You |
| `wiki/decisions.md` | Decisions made in this project, with scope and status. Written only after your yes | AI after your OK |
| `wiki/lessons.md` | Lessons learned in this project. Neutral ones are marked `shareable: yes`; the owner decides if and where to share them | AI |
| `wiki/catalog.md` | Reusable components and scripts in this project | AI |
| `wiki/sources.md` | Index of every source in `raw/` (`SRC-0001`, ...) | AI |
| `wiki/sources/` | One summary page per source (starts empty; `.gitkeep` only keeps the folder in Git) | AI |
| `wiki/topics/` | Topic pages built from the sources, with links back to them (starts empty) | AI |
| `wiki-system/templates/source.md`, `topic.md` | Templates the AI copies for each new source page and topic page | Kit |
| `wiki/archive/` | Old log entries and done tasks moved by the monthly cleanup, each with a summary (starts empty) | Script, AI |
| `wiki/proposals/` | Proposed changes to `rules/` or `skills/` | AI, you review |

## Rules: `rules/` (the project's own, protected)

The kit creates these starters once; then they belong to the project and upgrades never touch
them. Memory safety (S2, S3, S4, S9, no deleting memory) is in `wiki-system/safety.md`.

| Path | What it is |
|---|---|
| `rules/security.md` | S1, S5 to S8: secrets in code, packages, running code, incidents, asking before commit, push, deploy or spending |
| `rules/owner-rules.md` | Everything that always needs your OK, plus a section for your own project-specific rules |
| `rules/controls.md` | Which rules scripts actually enforce, and which are written policy only |
| `rules/incident.md` | Step by step: what to do if a key leaks |
| `rules/style.md` | This project's voice and conventions. It never leaves the project (how wiki pages are written: `wiki-system/style.md`) |

## Skills

| Path | What it is | Who writes it |
|---|---|---|
| `skills/own/` | Your own skills, one folder each with a `SKILL.md` | Protected |
| `wiki-system/skills/` | The wiki system's own skills (`ingest-source`) | Kit |
| `skills/github/` | Downloaded skills, plus a table recording the repository, version, licence and reviewer | Protected |
| `.claude/skills/` | Copies of approved skills that Claude Code loads | `wiki-system/scripts/sync-skills` |
| `.agents/skills/` | Copies of approved skills that Codex and Gemini CLI load | `wiki-system/scripts/sync-skills` |
| `.claude/settings.json` | Claude Code hooks: memory and reminders at session start, handoff reminders, path protection | Kit |

## Templates and slots

| Path | What it is |
|---|---|
| `wiki-system/prompts/ingest.md` | Prompt: add one new source from `raw/` to the wiki |
| `wiki-system/prompts/query.md` | Prompt: answer a question from the wiki, with sources |
| `wiki-system/prompts/lint.md` | Prompt: run the wiki health check and propose repairs |
| `wiki-system/prompts/handoff.md` | Prompt: write the handoff before a session ends or you switch tools |
| `engines/` | Empty slot for output engines, such as video or PDF generation. One folder per engine |
| `providers/` | Empty slot for external services and APIs. Enabling one needs your OK and a decision entry |

## Scripts: `wiki-system/scripts/`

| Script | What it does |
|---|---|
| `doctor` | One health check. Reports only, changes nothing |
| `task` | Add, finish, list and archive tasks |
| `search` | Search the wiki |
| `lint` | Wiki health report, including entry formats (decisions, lessons, tasks, log, catalog, sources, proposals). Proposes repairs, never rewrites |
| `build-index` | Rebuilds the page lists in `wiki/index.md` |
| `digest` | Short summary: recent log, open proposals, pending decisions |
| `cleanup` | Monthly upkeep: archives old log entries and done tasks (after your OK) |
| `setup-security` | Checks secret protection; `--install-pre-commit` turns on the commit check |
| `sync-skills` | Copies approved skills into the folders Claude Code, Codex and Gemini load |
| `py` | Runs a Python script with whichever Python 3 is installed (Windows-safe) |
| `hooks/session-memory` | Claude Code hook: loads memory, reminders, syncs skills, handoff reminders |
| `hooks/pre-commit` | Git hook: blocks committing `.env`, key files and key-like text, and runs `wiki-guard` (installed by `new-project --git`) |
| `hooks/wiki-guard` | Commit guard: blocks deleting wiki pages, decisions, lessons, tasks, sources, log entries or `raw/` files (moves to `wiki/archive/` pass; owner override `WIKI_GUARD_OWNER_OK=1`) |
| `hooks/protect-paths` | Claude Code hook, on by default: blocks edits to `wiki-system/`, `rules/`, `skills/`, `raw/` and `.env`, edits that remove wiki entries, `--no-verify` and `rm` in `wiki/` or `raw/` |

## Only in the kit, not in projects

| Path | What it is |
|---|---|
| `scripts/` | Kit-only tools; a project gets none of them |
| `scripts/new-project` | Creates a new project |
| `scripts/upgrade-project` | Brings an existing project up to the current kit version |
| `scripts/adopt-project` | Gives a project started without the kit the kit's files, without changing its own |
| `.kit/plans/` | Design plans for kit changes |
| `.kit/MAINTAINING.md` | Rules for an AI or person working on the kit itself (the files are templates) |
| `.kit/README.project.md` | The template for each project's own `README.md` |
| `tests/smoke.sh` | Smoke test: creates a project and runs every script |
| `.github/workflows/test.yml` | Runs the smoke test on GitHub (Linux, macOS, Windows) for every change |
| `README.md`, `FAQ.md`, `STRUCTURE.md`, `CHANGELOG.md` | The kit's own documentation |
