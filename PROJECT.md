# PROJECT.md: how {{PROJECT_NAME}} works

The project's own guide: what it is, how it is built, where everything lives. It belongs to
the project (the kit creates it once and never changes it). Keep it current: when the
structure changes, the AI proposes an update here and the owner approves it.
How the memory works is not here; that is `wiki-system/WIKI.md`.

## What this project is
- Type: {{PROJECT_TYPE}} | Owner: {{OWNER_NAME}} | Started: {{CREATED_DATE}}
- Purpose: (owner to add: one or two sentences)

## Stack and architecture
- Framework, language, main libraries: (to add)
- How the parts fit together: (to add, or link to a decision in `wiki/decisions.md`)

## Where things live
| What | Where |
|---|---|
| Code | `src/` (change this if the project uses another layout) |
| Images, photos, logos, fonts the product uses | `src/assets/` (to confirm) |
| Build output | (to add, e.g. `dist/`) |
| Deliverables waiting for the owner | `output/` |
| Source material to read (briefs, PDFs, notes) | `raw/` (private ones in `raw/private/`) |
| The project's memory (decisions, tasks, handoff) | `wiki/` |
| The project's rules and style | `rules/` |
| The project's skills (workflows) | `skills/own/`, `skills/github/` |

## How to work on it
- Install, run, test, build: (to add the commands)
- Conventions: see `rules/style.md`. Approvals: see `rules/owner-rules.md` and `rules/security.md`.
- Deploy: (to add; only the build output goes public, never `wiki/`, `raw/`, `rules/`)

## Short facts every agent should know
- (to add)
