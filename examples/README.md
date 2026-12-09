# Examples (inactive)

Nothing in this folder is active. Put inactive configuration examples here.

The Claude Code path-protection hook used to live here as an example. Since kit 0.5.1 it is
on by default in `.claude/settings.json` (`wiki-system/scripts/hooks/protect-paths`). To turn it off, remove
the `PreToolUse` entry from that file (owner decision; record it in `wiki/decisions.md`).

Other agent tools (Gemini CLI, Codex, etc.) have their own hook or permission systems; the kit
does not ship configs for them. The commit guard (`wiki-system/scripts/hooks/pre-commit` with
`wiki-system/scripts/hooks/wiki-guard`) covers every tool when it commits.
