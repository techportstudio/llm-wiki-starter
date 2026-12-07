# Examples (inactive)

Nothing in this folder is active. To try the Claude Code path-protection hook:

1. Owner approves (it changes agent behaviour).
2. Copy `claude-settings.example.json` to `.claude/settings.json` (merge if one exists).
3. Test: ask the agent to edit `rules/style.md`; the edit should be blocked.
4. Only then mark the control as enforced in `rules/controls.md`, with date and result.

Other agent tools (Gemini CLI, Codex, etc.) have their own hook or permission
systems; the kit does not ship configs for them yet.
