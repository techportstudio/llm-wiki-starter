---
title: Overview
type: overview
summary: The whole project at a glance: what it is, stack, where things live, how to run it
updated: {{CREATED_DATE}}
created_by: scripts/new-project
updated_by: scripts/new-project
---
# Overview: {{PROJECT_NAME}}

The project at a glance. Every AI reads it at session start, so keep it short (under 60
lines): only the current state. When something changes, overwrite the old line with the new
one; never append history here (git and `wiki/log.md` keep it). Update `updated` and
`updated_by`. Details and reasons go in topic pages and `decisions.md`, linked here.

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
