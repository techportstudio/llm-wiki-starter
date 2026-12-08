# LLM Wiki Starter Kit (v0.3.0)

## Why use this kit

The kit helps your AI work on a project the way a long-term teammate would.

* **It remembers between chats.** The AI writes what it learns into `wiki/`, so a new session picks up where the last one stopped. You don't have to explain the project again.
* **You can switch models.** Claude, Gemini or another AI reads the same `AGENTS.md` and wiki, and `handoff.md` says what is left to do.
* **Facts stay traceable.** Each claim links back to its source in `raw/`, so you can check where it came from.
* **Projects stay separate.** One client's style or code doesn't leak into another project.
* **It's safer.** Keys stay in `.env`, and the AI must ask before deleting, deploying or spending money.
* **Every project starts the same way.** One command gives you the same clean setup each time.

## About this folder
This folder is both the kit and a blank project template. Placeholders like
`{{PROJECT_NAME}}` are filled in when you create a project.

## Create a project (never prompts)
```bash
./scripts/new-project --name "ecommerce-api" --type "backend-service" \
  --owner "DevOps Team" --non-interactive
# positional form:  ./scripts/new-project ecommerce-api backend-service "DevOps Team"
# env form:         PROJECT_NAME=x PROJECT_TYPE=y OWNER_NAME=z ./scripts/new-project
# no arguments:     creates my-new-project (general-software, "System Owner")
```
Run from the kit folder, the project is created next to the kit (`../<name>`); run from
anywhere else, it goes in the current folder. Extra flags: `--dest DIR`, `--git` (runs
`git init`, no commit). It refuses to write into a non-empty folder instead of asking.
Secret files (`.env*` except `.env.example`, keys, certificates, credentials JSON) are
never copied, and the project does not get `scripts/new-project` itself.

## Scripts
| Script | What it does | Writes files? |
|---|---|---|
| `new-project` | Copies the kit and fills placeholders | Only the new folder |
| `setup-security` | Tests ignore rules, scans for key patterns, reports controls | Only with `--install-pre-commit` |
| `register-project` | Starts a proposal to add this project to the Second Brain registry | `wiki/proposals/` |
| `new-lesson` | Starts an upward lesson proposal for the Second Brain | `wiki/proposals/` |
| `send-upward` | Checks a finished proposal and copies it to the Second Brain inbox | Only the inbox folder |
| `lint` | Wiki health report | Only `--archive-log --apply` |
| `build-index` | Rebuilds page lists in `wiki/index.md` | Only with `--apply` |
| `cleanup` | Monthly: log archive, stale flags, secrets check, index | Only with `--apply` |
| `digest` | Recent log, open proposals, pending decisions | No |
| `task` | Add, finish and list work items in `wiki/tasks.md` | `wiki/tasks.md` |
| `search` | Ranked search of the wiki; `--central` adds the Second Brain (read-only) | No |
| `doctor` | One health check: setup, hooks, Second Brain link, lint, secrets | No |
| `hooks/session-memory` | Claude Code hooks: load memory at start, keep the handoff current | Only `.claude/state/` |

## Session memory (automatic in Claude Code)
Every project ships `.claude/settings.json` with three hooks:
- **Start:** the agent gets the last handoff, open tasks, pending decisions and recent log
  before you type anything.
- **While working:** when files changed since `wiki/handoff.md` was last updated, the agent
  is asked once to update it (at most every 30 minutes; `session.handoff_reminder_minutes`
  in `config.yaml`, 0 turns it off).
- **End:** if the session closes with an out-of-date handoff, the next session is told
  which files changed and updates it first.

The handoff is plain Markdown, so Codex, Gemini or a local model can continue from it;
`AGENTS.md` tells every tool to read it first. Hooks write only to `.claude/state/`
(git-ignored); the agent writes the wiki.

## Sending knowledge up to a Second Brain
Upward proposals use the Second Brain's inbox format, so its checks accept them as-is.
```bash
scripts/register-project --stack "Python, Ollama" --tags "rag, local-llm"   # once per project
scripts/new-lesson --title "Chunk size 512 beat 1024 for code search" --target lessons
# fill in the TODOs and tick the privacy checklist in the new file, then:
scripts/send-upward wiki/proposals/<file>.md
```
`send-upward` refuses files that still have TODOs, unticked boxes or key-like text.
Set `central_inbox.path` in `config.yaml` once, or pass `--inbox DIR`.

## Policy versus enforced
See `rules/controls.md`. Out of the box every protection is written policy except
`.gitignore`, which `setup-security` can test once the project is a Git repo.
The pre-commit hook and the Claude Code path hook ship but are not installed. The session
memory hooks are on by default; they load and remind, they do not protect anything.
The `lnk` approval hooks named in the original spec are not included.
