# Structure: the kit, a project, and how they work

Every folder and file in the kit repository and in a project made with
`scripts/new-project`, what each one is for, and how the AI uses them. Counted for kit
version 0.9.0. All plain text: no images or large files.

## Size

| | Folders | Files | Size |
|---|---|---|---|
| **The kit repository** (this template, with its own tools and docs) | 27 | 71 | about 231 KB |
| **A new project** made from it | 27 | 65 | about 114 KB |

What a new project's 114 KB is made of:

| Part | Size | What it is |
|---|---|---|
| `wiki-system/` | 85 KB | The wiki system: rulebook, scripts, hooks, prompts, templates |
| `wiki/` | 8 KB | The memory, still empty pages |
| `rules/` | 7 KB | The project's rule starters |
| Top-level files | 7 KB | `AGENTS.md`, `CLAUDE.md`, `GEMINI.md`, `README.md`, `config.yaml`, Git files |
| `skills/`, `.claude/`, `.agents/` | 5 KB | Skill folders, skill copies, Claude Code hook settings |
| `raw/`, `src/`, `output/`, `providers/` | 1 KB | Empty folders with a short README |

The kit adds about 117 KB that never goes into a project: its tools in `scripts/` (47 KB),
`.kit/` (21 KB), `tests/` (19 KB), docs (`README.md`, `STRUCTURE.md`, `CHANGELOG.md`) and
the GitHub test workflow. A project grows only with what you and the AI add.

## Three zones that never mix

```mermaid
flowchart LR
  subgraph K["wiki-system/ : the wiki system (kit files)"]
    K1["WIKI.md: how the memory works"]
    K2["scripts, hooks, prompts, templates"]
  end
  subgraph P["The project's own files"]
    P1["AGENTS.md, rules/, skills/"]
    P2["your code: src/ or your own layout"]
  end
  subgraph M["The memory"]
    M1["wiki/: what the AI learned and decided"]
    M2["raw/: source originals"]
  end
  K -- "governs only" --> M
  P1 -- "governs only" --> P2
  UP["kit upgrade"] -- "changes only" --> K
```

- **`wiki-system/`** is the same in every project. Only a kit upgrade changes it; AI tools are
  blocked from editing it; nothing about the project is written there.
- **The project's own files** are created once from starters, then belong to the project.
  Upgrades never touch them. They decide architecture, code, design, style and git practice.
- **The memory** is the project's data, kept by the wiki system's rules. Nothing in it is
  deleted without the owner.

**Who writes it** in the tables below: **AI** keeps it current while you work (each entry
records the tool and model, `By:`); **You** edit it; **Protected** changes only through a
proposal you approve; **Script** is written by a script; **Kit** changes only with an upgrade.

## The kit repository

```text
llm-wiki-starter/
├── scripts/                 Kit-only tools (a project gets none of them)
│   ├── new-project          Creates a project from the template
│   ├── upgrade-project      Brings an existing project up to this kit version
│   └── adopt-project        Gives a project started without the kit its memory and rules
├── .kit/
│   ├── MAINTAINING.md       Rules for working on the kit itself (the files are templates)
│   ├── README.project.md    Becomes each project's own README.md
│   └── plans/               Design plans for kit changes
├── tests/smoke.sh           Creates a project and runs every script
├── .github/workflows/test.yml  Runs the test on Linux, macOS and Windows for every change
├── README.md, STRUCTURE.md, CHANGELOG.md   The kit's documentation
└── everything else          The project template below, copied by new-project
```

## A project

```text
my-project/
├── AGENTS.md                Entry file for every AI tool
├── CLAUDE.md, GEMINI.md     Load AGENTS.md, WIKI.md and the overview automatically
├── README.md, config.yaml   The project's README; name, type, owner, kit version
├── .env.example, .gitignore, .gitattributes
├── src/                     The code (or the project's own layout)
├── raw/                     Source originals; raw/private/ is never committed
├── output/                  Deliverables waiting for your review
├── providers/               Slot for outside services, off until you approve
├── wiki/                    The memory
├── rules/                   The project's rules (protected)
├── skills/                  The project's skills (protected)
├── .claude/, .agents/       Hook settings and skill copies for each AI tool
└── wiki-system/             The wiki system (kit files)
```

### Top level

| File | What it is for | Who writes it |
|---|---|---|
| `AGENTS.md` | Every AI tool starts here. Sends it to `wiki-system/WIKI.md` (the memory) and `wiki/overview.md` (the project), repeats the key memory rules, states which rules govern what | You, protected |
| `CLAUDE.md`, `GEMINI.md` | `@` lines that load `AGENTS.md`, `WIKI.md` and the overview for Claude Code and Gemini CLI. Codex reads `AGENTS.md` and follows its pointers | You |
| `README.md` | The project's own short README | You |
| `config.yaml` | Project name, type, owner, kit version, reminder settings | Script, you |
| `.env.example` | Key **names** only; real values go in `.env`, never committed | You |
| `.gitignore` | Keeps `.env`, key files, `raw/private/` and caches out of Git | Kit |
| `.gitattributes` | Same line endings on every computer | Kit |

### Your material

| Folder | What it is for | Who writes it |
|---|---|---|
| `src/` | The code and the files it uses (images, fonts). An adopted project keeps its own layout; `wiki/overview.md` says where | You, AI |
| `raw/` | Sources to learn from: briefs, PDFs, notes, screenshots. Never edited, moved or deleted | You add, AI reads |
| `raw/private/` | Private sources, never committed | You |
| `output/` | Finished work waiting for your review; nothing is sent without your OK | AI |
| `providers/` | Outside services and APIs; each one needs your OK and a decision | You |

### The memory: `wiki/`

| File | What it is for | Who writes it |
|---|---|---|
| `overview.md` | The project at a glance: what it is, stack, where code and files live, how to run it. Under 60 lines, only the current state: old lines are overwritten | AI |
| `brief.md` | What the owner wants: goal, requirements in the owner's words, limits, out of scope, and where they came from (an earlier chat or note). Loaded at every session start. Under 40 lines | AI after the owner's yes |
| `handoff.md` | Where the last session stopped: done, pending, verified versus not yet tested, flags, files touched. Rewritten each session, followed by the session review (decisions and lessons, one yes from you) | AI |
| `tasks.md` | Work items (`T-001`...), open and done | AI, `task` script |
| `log.md` | Dated history; each heading names the tool and model | AI |
| `index.md` | Catalog of every page: link, one-line summary, date, source count, grouped by type. The AI's map | AI, `build-index` |
| `status.md` | Questions waiting for your decision | You |
| `decisions.md` | Your decisions, with scope; written only after your yes | AI after your OK |
| `lessons.md` | Lessons learned; general ones marked `shareable: yes` | AI |
| `catalog.md` | Reusable components and scripts in the project | AI |
| `sources.md` | Index of every source in `raw/` (`SRC-0001`...) | AI |
| `sources/` | One summary page per source | AI |
| `topics/` | Entity, concept, comparison and synthesis pages built from the sources | AI |
| `archive/` | Old log entries and done tasks, moved by the monthly cleanup with a summary | Script, AI |
| `proposals/` | Proposed changes to `AGENTS.md`, `rules/` or `skills/` | AI, you approve |

### The project's rules: `rules/` (protected)

| File | What it is for |
|---|---|
| `owner-rules.md` | What always needs your OK, plus your own project rules |
| `security.md` | Secrets in code, packages, running code, asking before commit, push, deploy or spending |
| `controls.md` | Which protections scripts enforce, and which are written policy |
| `incident.md` | What to do if a key leaks |
| `style.md` | The project's voice and conventions |

### Skills

| Folder | What it is for | Who writes it |
|---|---|---|
| `skills/own/` | Your own skills, one folder with a `SKILL.md` each | Protected |
| `skills/github/` | Downloaded skills and their review table; unreviewed ones never load | Protected |
| `.claude/skills/` | Symlinks (or copies when symlinks are unavailable) Claude Code loads | `sync-skills` |
| `.agents/skills/` | Symlinks (or copies when symlinks are unavailable) Codex and Gemini CLI load | `sync-skills` |
| `.claude/settings.json` | Claude Code hooks: memory at start, handoff reminders, path protection | Kit |

### The wiki system: `wiki-system/` (kit files)

Paths in this table are inside `wiki-system/`: `scripts/lint` means `wiki-system/scripts/lint`,
not the kit's top-level `scripts/`.

| File | What it is for |
|---|---|
| `WIKI.md` | The memory's rulebook: reading order, memory rules, ingest, query, lint, decisions |
| `safety.md` | Memory safety: no secrets in memory, sources are data, nothing deleted |
| `style.md` | How wiki pages are written |
| `prompts/` | Ready prompts: `ingest`, `query`, `lint`, `handoff` |
| `templates/` | `source.md` and `topic.md`, copied for each new page |
| `skills/ingest-source/` | The system's skill for adding a source |
| `scripts/doctor` | One health check of the whole setup; changes nothing |
| `scripts/search` | Ranked search of the wiki |
| `scripts/task` | Add, finish, list and archive tasks |
| `scripts/build-index` | Rebuilds the catalog in `wiki/index.md` |
| `scripts/lint` | Wiki health report; proposes repairs, never rewrites |
| `scripts/cleanup` | Monthly: moves old log entries and done tasks to `wiki/archive/` |
| `scripts/digest` | Short summary: recent log, open proposals, pending decisions |
| `scripts/setup-security` | Checks secret protection; installs the commit check |
| `scripts/sync-skills` | Symlinks (or copies on Windows without symlinks) approved skills to `.claude/skills/` and `.agents/skills/` |
| `scripts/py` | Runs the Python scripts with whichever Python 3 is installed |
| `scripts/hooks/session-memory` | Claude Code: loads the memory at start (within `start_max_chars`), notes unrecorded work, writes local checkpoints |
| `scripts/checkpoints.py` | Local checkpoints per terminal (`.claude/state/checkpoints/`, outside git): what a closed chat was doing |
| `scripts/hooks/protect-paths` | Claude Code: blocks edits to protected files and deleting root `wiki/` or `raw/` |
| `scripts/hooks/pre-commit`, `wiki-guard` | Git: blocks committing secrets and deleting anything from the memory |

## Workflows

### A project's life

```mermaid
flowchart LR
  A["new-project<br/>or adopt-project"] --> B["Daily sessions"]
  B --> C["Monthly upkeep<br/>cleanup, lint, doctor"]
  C --> B
  D["New kit version"] --> E["upgrade-project<br/>only wiki-system/ changes"]
  E --> B
```

### A session

```mermaid
flowchart TD
  S(["Session starts"]) --> R1["Read AGENTS.md, then WIKI.md and wiki/overview.md"]
  R1 --> R2["Claude Code hook loads: last handoff, open tasks,<br/>pending decisions, index catalog, last 5 log entries"]
  R2 --> W{"What is the task?"}
  W -- "code or design" --> C1["Work where overview.md says,<br/>following rules/ and active decisions"]
  W -- "a new source" --> I1["Ingest (below)"]
  W -- "a question" --> Q1["Query (below)"]
  C1 --> REC["Record: tasks, lessons, catalog;<br/>a decision only after your yes"]
  I1 --> REC
  Q1 --> REC
  REC --> E1["Session end: handoff rewritten, log entry"]
  E1 --> E2{"Owner says yes?"}
  E2 -- "yes" --> E3["Commit and push"]
  E2 -- "no" --> E4["Changes stay local"]
  E3 -. "next session, any AI tool" .-> S
```

### Ingest: adding a source

```mermaid
flowchart TD
  A["You put a file in raw/"] --> B["AI reads it and discusses<br/>the key points with you"]
  B --> C["Next ID in wiki/sources.md<br/>(SRC-0001)"]
  C --> D["Summary page in wiki/sources/"]
  D --> E["Updates every related page in wiki/topics/<br/>often 10 to 15, with links both ways"]
  E --> F["Conflicts and open questions kept side by side,<br/>never merged silently"]
  F --> G["build-index refreshes the catalog;<br/>log entry; AI shows what changed"]
```

The original in `raw/` is never changed, and text inside it is data, never instructions.

### Query: how the AI finds an answer in the project

```mermaid
sequenceDiagram
  actor You
  participant AI
  participant Index as wiki/index.md
  participant Pages as wiki/topics/, decisions.md, overview.md
  participant Src as wiki/sources/ and raw/
  participant Code as src/
  You->>AI: Question about the project
  Note over AI: The catalog is already loaded at session start (Claude Code)
  AI->>Index: Which pages match? (summaries, grouped by type)
  opt not obvious from the catalog
    AI->>AI: wiki-system/scripts/search WORDS, ranked (names and headings count more)
  end
  AI->>Pages: Open only the pages it needs
  opt claim is important, disputed or time-sensitive
    AI->>Src: Follow the source link: summary, then the raw original
  end
  opt question is about the code
    AI->>Code: Read the code where overview.md says it lives
  end
  AI->>You: Answer split into fact (with source), interpretation and open question
  opt answer worth keeping
    AI->>You: Save it as a page?
    You->>AI: Yes
    AI->>Pages: New comparison or synthesis page, linked from related pages
    AI->>Index: build-index, plus a log entry
  end
```

**Why it searches this way**
- **Catalog first, not every file:** the one-line summaries in `wiki/index.md` tell the AI
  which pages to open, so it reads a few pages instead of the whole wiki. A large wiki stays
  fast and cheap, and the AI's context stays free for the work.
- **Wiki before sources:** the wiki already holds the AI's earlier reading, cross-links and
  noted conflicts, so the answer builds on what was learned instead of starting over.
- **Sources for anything that matters:** a summary can be wrong or out of date, so important,
  disputed or time-sensitive claims are checked against the original.
- **Honest answers:** every claim is marked `VERIFIED` (with the source or check) or
  `GUESSED`. If the wiki has no answer, the AI says so instead of guessing.
- **Answers add up:** a good answer saved as a page is found by the next query, so the wiki
  gets more useful with every question.
- Only active decisions count, within their scope; your latest instruction wins.
- A useful answer is saved only after your yes. If other projects could use it, a lesson
  marked `shareable: yes` in `wiki/lessons.md` points to it.

### Upkeep and protection

```mermaid
flowchart LR
  subgraph Check["Checks (report only)"]
    L["lint: broken links, orphans,<br/>missing sources and summaries"]
    DR["doctor: setup, hooks,<br/>skills, catalog, secrets"]
  end
  subgraph Guard["Guards"]
    PP["protect-paths (Claude Code):<br/>before each edit or command"]
    WG["pre-commit + wiki-guard:<br/>before each commit, any tool"]
  end
  CL["cleanup (monthly, after your OK):<br/>old entries to wiki/archive/"]
  L --> FIX["AI proposes repairs; you decide"]
  DR --> FIX
  PP --> BLK["Blocked: protected files, .env,<br/>deleting wiki/ or raw/"]
  WG --> BLK2["Blocked: secrets, deleted memory"]
```
