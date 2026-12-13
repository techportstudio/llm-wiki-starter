---
title: Log
updated: {{CREATED_DATE}}
---
# Log

Append-only. Newest entries at the bottom. Format:
`## [YYYY-MM-DD] <ingest|query|lint|decision|change|handoff|setup> | <short title> | <tool> (<model>)`
(scripts write their own name instead of a tool).
Entries older than 30 days move to `archive/` via `wiki-system/scripts/cleanup --apply`.

## [{{CREATED_DATE}}] setup | Project created from starter kit | scripts/new-project
- Created by scripts/new-project for owner {{OWNER_NAME}}.
- Pending owner decisions listed in [status](status.md).
