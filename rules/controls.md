# Controls register: policy versus enforced (PROTECTED)

A control is **enforced** only after it is installed AND checked, with a date and
evidence. Until then it is **policy**: a written rule agents are asked to follow.
Update this table only with evidence (command run and result).

| Control | Rule | Kit provides | Status | Installed / checked | Evidence |
|---|---|---|---|---|---|
| `.env` and key files git-ignored | S1, S2 | `.gitignore` | Policy until tested | | `wiki-system/scripts/setup-security` checks it |
| Pre-commit secret and `.env` check | S2 | `wiki-system/scripts/hooks/pre-commit` | Installed automatically by `new-project --git`; otherwise not installed | | Session start reminds when missing; `wiki-system/scripts/setup-security --install-pre-commit` |
| Secret pattern scan of wiki/raw/src | S2 | `wiki-system/scripts/setup-security` | Manual, on demand | | Pattern list is basic, not a full scanner |
| Session memory hooks (load context, handoff reminder) | Continuity, not security | `.claude/settings.json` + `wiki-system/scripts/hooks/session-memory` | Shipped on | | `wiki-system/scripts/doctor` checks the config; test once in a new session |
| Agent hook guarding only the memory (since 0.8): blocks edits to wiki-system/, existing raw/ files, .env files and edits that remove wiki entries; blocks `git commit --no-verify`, setting the owner override and `rm` in wiki/ or raw/. Project files (rules/, skills/, code) stay free | Memory protected, no deletion | `.claude/settings.json` (PreToolUse, Claude Code) and `.agents/hooks.json` (PreToolUse, Gemini/Antigravity) + `wiki-system/scripts/hooks/protect-paths` | Shipped on since 0.5.1 (Claude Code), 0.8 (Gemini) | | Test once: ask the agent to remove a decision heading; it must be blocked. Codex has no such hook |
| Commit guard: no deleting wiki pages, entries (D-, L-, T-, SRC-, log headings) or raw/ files | No deletion | `wiki-system/scripts/hooks/wiki-guard`, run by `wiki-system/scripts/hooks/pre-commit` | Installed with the pre-commit check (`new-project --git`) | | Works for every tool that commits; moves into wiki/archive/ pass. Owner override: `WIKI_GUARD_OWNER_OK=1 git commit`. A local hook can be skipped with `--no-verify`; Claude's hook blocks that, other tools only by rule |
| Who wrote each entry (By, Changed, log and commit tool) | Provenance | wiki-system/WIKI.md memory rule 8, templates, `wiki-system/scripts/task --by` | Policy; `wiki-system/scripts/lint` warns when missing | | Self-reported by the AI tool: a statement, not proof. Git history is the check |
| `lnk` approval hooks (`lnk approve <id>`) | Hard stop | Nothing | Not available | | Tool not identified; see status.md |
| Ask before commit and push | S8 | rules/security.md, owner-rules.md | Policy only | | No technical gate; the agent tool's own permission settings can enforce it |
| Branch protection | Hard stop | Nothing | Not configured | | Needs a Git host and owner action |
| Prompt injection defense | S3 | wiki-system/WIKI.md memory rule 3 | Policy only | | No technical filter |
| Exfiltration guard | S4 | wiki-system/WIKI.md memory rule 4 | Policy only | | No network control |
| Package and execution approval | S5, S6 | rules/security.md | Policy only | | Depends on the agent tool's own permission settings |
| Ask before recording a decision | Decisions | wiki-system/WIKI.md "Decisions" section | Policy only | | |
| Only reviewed skills load in AI tools | S5, S6 | `wiki-system/scripts/sync-skills` | Shipped on | | Symlinks (or copies when symlinks are unavailable) `wiki-system/skills/`, `skills/own/` and reviewed `skills/github/` entries only |
| Self-contained project | S9 | No link or sync script ships with the kit (since 0.5.0) | Policy only | | Nothing in the kit connects to an outside knowledge base |
