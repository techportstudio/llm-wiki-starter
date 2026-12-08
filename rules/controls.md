# Controls register: policy versus enforced (PROTECTED)

A control is **enforced** only after it is installed AND checked, with a date and
evidence. Until then it is **policy**: a written rule agents are asked to follow.
Update this table only with evidence (command run and result).

| Control | Rule | Kit provides | Status | Installed / checked | Evidence |
|---|---|---|---|---|---|
| `.env` and key files git-ignored | S1, S2 | `.gitignore` | Policy until tested | | `scripts/setup-security` checks it |
| Pre-commit secret and `.env` check | S2 | `scripts/hooks/pre-commit` | Installed automatically by `new-project --git`; otherwise not installed | | Session start reminds when missing; `scripts/setup-security --install-pre-commit` |
| Secret pattern scan of wiki/raw/src | S2 | `scripts/setup-security` | Manual, on demand | | Pattern list is basic, not a full scanner |
| Session memory hooks (load context, handoff reminder) | Continuity, not security | `.claude/settings.json` + `scripts/hooks/session-memory` | Shipped on | | `scripts/doctor` checks the config; test once in a new session |
| Agent hook blocking edits to rules/, skills/, raw/ | Protected files | `examples/claude-settings.example.json` + `scripts/hooks/protect-paths` | Not installed | | Replace `.claude/settings.json` with it (it keeps the session hooks), then test |
| `lnk` approval hooks (`lnk approve <id>`) | Hard stop | Nothing | Not available | | Tool not identified; see status.md |
| Ask before commit and push | S8 | AGENTS.md rule 3, owner-rules.md | Policy only | | No technical gate; the agent tool's own permission settings can enforce it |
| Branch protection | Hard stop | Nothing | Not configured | | Needs a Git host and owner action |
| Prompt injection defense | S3 | AGENTS.md rule 5 | Policy only | | No technical filter |
| Exfiltration guard | S4 | AGENTS.md rule 6 | Policy only | | No network control |
| Package and execution approval | S5, S6 | AGENTS.md rule 3 | Policy only | | Depends on the agent tool's own permission settings |
| Upward drafts checked before sending | S2, S9 | `scripts/send-upward` | Enforced by script | | Refuses TODOs, unticked privacy boxes and key-like text; cannot detect client names |
| Ask before recording a decision | Decisions | AGENTS.md "Decisions" section | Policy only | | |
| Auto-link to Second Brain at project creation | S9 (upward only) | `scripts/link-second-brain` + `scripts/new-project` | Shipped on once linked | | Links and drafts only; nothing is sent without `send-upward` |
| Only reviewed skills load in AI tools | S5, S6 | `scripts/sync-skills` | Shipped on | | Copies `skills/own/` and reviewed `skills/github/` entries only |
| No downward sync | S9 | `central_inbox.auto_sync_down: false` | Policy only | | No script syncs down |
