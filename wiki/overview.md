---
title: Overview
type: overview
summary: The whole project at a glance: what it is, stack, where things live, how to run it
updated: {{CREATED_DATE}}
created_by: scripts/new-project
updated_by: scripts/new-project
---
# Overview: {{PROJECT_NAME}}

The project at a glance, the wiki's overview page. Read it right after `wiki/index.md`.
Keep it a short map (under 80 lines): when the structure changes, update this page and add a
`Changed:` line; details, reasons and history go in topic pages and `decisions.md`, linked here.

## What this project is
- Type: {{PROJECT_TYPE}} | Owner: {{OWNER_NAME}} | Started: {{CREATED_DATE}}
- Purpose: (owner to add: one or two sentences)

## Stack and architecture
- Framework, language, main libraries: (to add)
- How the parts fit together: (to add, or link a decision in [decisions](decisions.md))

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
- Conventions: `rules/style.md`. Approvals: `rules/owner-rules.md`, `rules/security.md`.
- Deploy: (to add; only the build output goes public, never `wiki/`, `raw/`, `rules/`)

## Changes
- (one line per change: Changed: <tool> (<model>), YYYY-MM-DD, <what>)
