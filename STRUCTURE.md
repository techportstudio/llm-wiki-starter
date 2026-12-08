# Project structure

| | Folders | Files | Size |
|---|---|---|---|
| A new project made with the kit | 27 | 68 | about 105 KB |
| The template (this kit repository) | 25 | 71 | about 165 KB |

Files by type:

| Type | New project | Template (kit repository) |
|---|---|---|
| Markdown pages (`.md`) | 37 | 39 |
| Scripts (`scripts/`, including 3 hooks) | 19 | 21 |
| Test script (`tests/`) | 0 | 1 |
| Settings (`.json`) | 2 | 2 |
| Settings (`.yaml`, `.yml`) | 1 | 2 |
| Git and setup files (`.gitignore`, `.gitattributes`, `.env.example`) | 3 | 3 |
| Placeholders that keep empty folders and mark skill copies (`.gitkeep`, `.from-kit`) | 6 | 3 |
| **Total** | **68** | **71** |

All plain text: no images or large files. Counted for kit version 0.4.6; a project grows only
with what you add.

Every folder and file in a project created with `scripts/new-project`, and what each one is
for. For how they work together, see the workflow in the [README](README.md); for common
questions, the [FAQ](FAQ.md).

**Who writes it:** **AI** means the agent keeps it up to date while you work. **You** means it is
yours to edit. **Protected** means it changes only through a proposal you approve. **Script**
means a script creates or updates it. Most folders also contain a short `README.md` that
explains the folder; those aren't listed separately.

## Workflow: how the folders work together

```mermaid
flowchart TD
  subgraph A["1. Setup (once per project)"]
    NP["scripts/new-project"] --> CFG["config.yaml, AGENTS.md, rules/"]
    NP --> SK["skills/ copied to .claude/skills/ and .agents/skills/"]
    NP --> REG["wiki/proposals/: registration draft"]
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
    CLEAN["scripts/cleanup (monthly): wiki/archive/"]
    DOC["scripts/doctor: health check"]
    UP["kit scripts/upgrade-project: newer kit version"]
  end
  subgraph D["4. Up to the Second Brain"]
    DRAFT["wiki/proposals/: lessons, tools, code, sources"] --> SEND["scripts/send-upward<br/>after your review"]
  end
  CFG --> START
  REC -. reusable .-> DRAFT
  REG --> SEND
  SEND --> INBOX[("second-brain/inbox/")]
```

### Every folder, with the steps that use it

Step numbers: **1** Setup · **2** Session start · **3** Work · **4** Record · **5** Session end ·
**6** Upkeep · **7** Up to the Second Brain · **R** Rules, always apply · **S** Optional slot.

```text
project-name/
├── AGENTS.md                Rulebook; every AI reads it first                  [1] [2] [R]
├── CLAUDE.md, GEMINI.md     Pointers to AGENTS.md for Claude and Gemini        [2]
├── README.md                The project's own short README                     [1]
├── config.yaml              Name, type, owner, kit version, Second Brain path  [1] [6] [7]
├── .env.example             Key names only; real keys go in .env               [1] [R]
├── .gitignore               Keeps .env, keys, raw/private/ out of Git          [5] [R]
├── .gitattributes           Same line endings on every computer                [5]
├── raw/                     Sources in: briefs, PDFs, notes; never edited      [3]
│   └── private/             Private sources; never committed                   [3] [R]
├── src/                     Code and the files it uses (logo, images)          [3] [5]
├── output/                  Deliverables waiting for your review               [3]
├── wiki/                    The project's memory
│   ├── handoff.md           Where things stand                                 [2] [5]
│   ├── tasks.md             Work items                                         [2] [4] [6]
│   ├── log.md               Dated history                                      [2] [5] [6]
│   ├── index.md             Map of all wiki pages                              [2] [3]
│   ├── status.md            Decisions still waiting for you                    [1] [2]
│   ├── decisions.md         Decisions, written after your OK                   [4] [7]
│   ├── lessons.md           Lessons learned                                    [4] [7]
│   ├── catalog.md           Reusable components and scripts                    [4] [7]
│   ├── sources.md           Index of sources (SRC-0001, ...)                   [3]
│   ├── sources/             One summary per source                             [3]
│   ├── topics/              Topic pages built from the sources                 [3]
│   ├── _templates/          Templates for source and topic pages               [3]
│   ├── archive/             Old log entries and done tasks, summarized         [6]
│   └── proposals/           Drafts for the Second Brain; rule-change proposals [1] [7] [R]
├── rules/                   Protected limits                                   [R]
│   ├── safety.md            S1 to S9                                           [R]
│   ├── owner-rules.md       What needs your OK; your project rules             [R]
│   ├── controls.md          Enforced by scripts or policy only                 [R] [6]
│   ├── incident.md          If a key leaks                                     [R]
│   └── style.md             This project's voice                               [3] [R]
├── skills/                  Protected recipes
│   ├── own/                 Your skills (comes with ingest-source)             [1] [3]
│   └── github/              Downloaded skills and their review table           [1] [3] [R]
├── .claude/
│   ├── settings.json        Claude Code hooks: memory, reminders               [2] [5]
│   └── skills/              Skill copies for Claude Code                       [1] [2]
├── .agents/skills/          Skill copies for Codex and Gemini                  [1] [2]
├── prompts/                 Ready prompts: ingest, query, lint, handoff        [3] [5] [6]
├── engines/                 Empty slot: output engines (video, PDF)            [S]
├── providers/               Empty slot: external services; needs your OK       [S] [R]
├── examples/                Inactive extras (path-protection hook)             [S]
└── scripts/
    ├── new-entry, new-lesson, register-project, send-upward, link-second-brain [7]
    ├── task, search                                                            [3] [4]
    ├── doctor, lint, build-index, digest, cleanup, setup-security              [6]
    ├── sync-skills                                                             [1] [2]
    ├── py, _upward.sh       Helpers used by the other scripts
    └── hooks/               session-memory [2] [5], pre-commit [5] [R], protect-paths [R]

second-brain/inbox/          Outside the project: the only place anything is sent  [7]
```

| Step | What happens |
|---|---|
| 1. Setup | `new-project` fills `config.yaml` and the placeholders, copies `rules/` and `skills/`, syncs skills, links the Second Brain and drafts the registration |
| 2. Session start | The AI reads `AGENTS.md`, the handoff, open tasks, the index and the recent log; Claude Code hooks also show reminders |
| 3. Work | Sources go into `raw/` and are summarized in `wiki/sources/` and `wiki/topics/`; code goes in `src/`; deliverables in `output/` |
| 4. Record | Tasks, lessons and reusable components are written down; decisions only after your OK |
| 5. Session end | The handoff is rewritten and the log gets an entry; commit and push after your OK |
| 6. Upkeep | Monthly cleanup to `wiki/archive/`, health checks with `doctor`, kit upgrades with `upgrade-project` |
| 7. Up to the Second Brain | Reviewed drafts in `wiki/proposals/` go to the Second Brain's `inbox/` with `send-upward` |
| R. Rules | `rules/`, `AGENTS.md` and the protected folders set the limits for every step |
| S. Slots | `engines/`, `providers/` and `examples/` stay inactive until you add or enable something |

## Top level

| Path | What it is | Who writes it |
|---|---|---|
| `AGENTS.md` | The rulebook. Every AI tool reads it first, every session | Protected |
| `CLAUDE.md`, `GEMINI.md` | One-line pointers that send Claude and Gemini to `AGENTS.md` (Codex reads `AGENTS.md` directly) | Kit |
| `README.md` | The project's own short README | You |
| `config.yaml` | Project name, type, owner, kit version and the Second Brain inbox path | Script, you |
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
| `wiki/tasks.md` | Work items (`T-001`, ...), open and done | AI, `scripts/task` |
| `wiki/log.md` | Dated history, newest at the bottom | AI |
| `wiki/index.md` | Map of every wiki page. The AI starts here to find things | AI, `scripts/build-index` |
| `wiki/status.md` | Decisions still waiting for you (scope, privacy, retention, ...) | You |
| `wiki/decisions.md` | Decisions made in this project, with scope and status. Written only after your yes | AI after your OK |
| `wiki/lessons.md` | Lessons learned in this project | AI |
| `wiki/catalog.md` | Reusable components and scripts in this project | AI |
| `wiki/sources.md` | Index of every source in `raw/` (`SRC-0001`, ...) | AI |
| `wiki/sources/` | One summary page per source (starts empty; `.gitkeep` only keeps the folder in Git) | AI |
| `wiki/topics/` | Topic pages built from the sources, with links back to them (starts empty) | AI |
| `wiki/_templates/source.md`, `topic.md` | Templates the AI copies for each new source page and topic page | Kit |
| `wiki/archive/` | Old log entries and done tasks moved by the monthly cleanup, each with a summary (starts empty) | Script, AI |
| `wiki/proposals/` | Drafts for the Second Brain, and proposed changes to `rules/` or `skills/` | AI, you review |

## Rules: `rules/` (protected)

| Path | What it is |
|---|---|
| `rules/safety.md` | Safety rules S1 to S9: secrets, injection, packages, destructive actions, boundaries |
| `rules/owner-rules.md` | Everything that always needs your OK, plus a section for your own project-specific rules |
| `rules/controls.md` | Which rules scripts actually enforce, and which are written policy only |
| `rules/incident.md` | Step by step: what to do if a key leaks |
| `rules/style.md` | This project's voice and writing style. It never leaves the project |

## Skills

| Path | What it is | Who writes it |
|---|---|---|
| `skills/own/` | Your own skills, one folder each with a `SKILL.md`. Comes with `ingest-source` | Protected |
| `skills/github/` | Downloaded skills, plus a table recording the repository, version, licence and reviewer | Protected |
| `.claude/skills/` | Copies of approved skills that Claude Code loads | `scripts/sync-skills` |
| `.agents/skills/` | Copies of approved skills that Codex and Gemini CLI load | `scripts/sync-skills` |
| `.claude/settings.json` | Claude Code hooks: memory and reminders at session start, handoff reminders | Kit |

## Templates and slots

| Path | What it is |
|---|---|
| `prompts/ingest.md` | Prompt: add one new source from `raw/` to the wiki |
| `prompts/query.md` | Prompt: answer a question from the wiki, with sources |
| `prompts/lint.md` | Prompt: run the wiki health check and propose repairs |
| `prompts/handoff.md` | Prompt: write the handoff before a session ends or you switch tools |
| `engines/` | Empty slot for output engines, such as video or PDF generation. One folder per engine |
| `providers/` | Empty slot for external services and APIs. Enabling one needs your OK and a decision entry |
| `examples/claude-settings.example.json` | Inactive: Claude Code settings that add the path-protection hook (keeps the session hooks) |

## Scripts: `scripts/`

| Script | What it does |
|---|---|
| `doctor` | One health check. Reports only, changes nothing |
| `task` | Add, finish, list and archive tasks |
| `search` | Search the wiki; `--central` also searches the Second Brain (read-only) |
| `lint` | Wiki health report. Proposes repairs, never rewrites |
| `build-index` | Rebuilds the page lists in `wiki/index.md` |
| `digest` | Short summary: recent log, open drafts, pending decisions |
| `cleanup` | Monthly upkeep: archives old log entries and done tasks (after your OK) |
| `setup-security` | Checks secret protection; `--install-pre-commit` turns on the commit check |
| `sync-skills` | Copies approved skills into the folders Claude Code, Codex and Gemini load |
| `link-second-brain` | Saves your Second Brain inbox once per computer |
| `register-project` | Drafts this project's registration for the Second Brain |
| `new-lesson` | Drafts a lesson for the Second Brain |
| `new-entry` | Drafts a tool, reusable code or source entry for the Second Brain |
| `send-upward` | Checks a finished draft and copies it to the Second Brain inbox |
| `py` | Runs a Python script with whichever Python 3 is installed (Windows-safe) |
| `_upward.sh` | Shared helper for the Second Brain scripts (not run directly) |
| `hooks/session-memory` | Claude Code hook: loads memory, reminders, syncs skills, handoff reminders |
| `hooks/pre-commit` | Git hook: blocks committing `.env`, key files and key-like text (install once) |
| `hooks/protect-paths` | Optional Claude Code hook: blocks edits to `rules/`, `skills/`, `raw/` and `.env` |

## Only in the kit, not in projects

| Path | What it is |
|---|---|
| `scripts/new-project` | Creates a new project |
| `scripts/upgrade-project` | Brings an existing project up to the current kit version |
| `.kit/README.project.md` | The template for each project's own `README.md` |
| `tests/smoke.sh` | Smoke test: creates a project and runs every script |
| `.github/workflows/test.yml` | Runs the smoke test on GitHub (Linux, macOS, Windows) for every change |
| `README.md`, `FAQ.md`, `STRUCTURE.md`, `CHANGELOG.md` | The kit's own documentation |
