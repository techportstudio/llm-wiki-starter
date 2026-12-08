# LLM Wiki Starter Kit (v0.1.0)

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
# no arguments:     creates ./my-new-project (general-software, "System Owner")
```
Extra flags: `--dest DIR` (default `./<name>`), `--git` (runs `git init`, no commit).
It refuses to write into a non-empty folder instead of asking.

## Scripts
| Script | What it does | Writes files? |
|---|---|---|
| `new-project` | Copies the kit and fills placeholders | Only the new folder |
| `setup-security` | Tests ignore rules, scans for key patterns, reports controls | Only with `--install-pre-commit` |
| `register-project` | Writes an upward registration proposal | `wiki/proposals/`, plus `--inbox DIR` copy |
| `lint` | Wiki health report | Only `--archive-log --apply` |
| `build-index` | Rebuilds page lists in `wiki/index.md` | Only with `--apply` |
| `cleanup` | Monthly: log archive, stale flags, secrets check, index | Only with `--apply` |
| `digest` | Recent log, open proposals, pending decisions | No |

## Policy versus enforced
See `rules/controls.md`. Out of the box every protection is written policy except
`.gitignore`, which `setup-security` can test once the project is a Git repo.
The pre-commit hook and the Claude Code path hook ship but are not installed.
The `lnk` approval hooks named in the original spec are not included.
