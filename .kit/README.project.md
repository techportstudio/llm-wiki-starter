# {{PROJECT_NAME}}

A project workspace built on the LLM wiki pattern: raw sources in `raw/` are
compiled by an AI agent into an interlinked Markdown wiki in `wiki/`, governed by
the wiki system's rules in `wiki-system/WIKI.md`. The project's own guide is `PROJECT.md`, its
rules are in `rules/` and `skills/`; `wiki-system/` holds kit files only and is never edited here.

- Agents: start with `AGENTS.md` (Claude Code and Gemini CLI read their pointer files).
- Owner: check `wiki/status.md` for pending decisions and `rules/controls.md` for
  which protections are enforced versus written policy.
- Questions: see the kit FAQ, https://github.com/techportstudio/llm-wiki-starter/blob/main/FAQ.md
- Every folder and file explained: https://github.com/techportstudio/llm-wiki-starter/blob/main/STRUCTURE.md
- Kit updates: from the kit folder, `scripts/upgrade-project <this folder>` (preview first,
  edited files are never overwritten). Claude Code tells you when a newer kit is available.
- Scripts need `bash` and Python 3.8+ (macOS, Linux, WSL or Git Bash on Windows).
  If `python3` is not found on Windows, run a script as `wiki-system/scripts/py scripts/<name>`; the
  Claude Code hooks already use `wiki-system/scripts/py`.

## Deploying: only `src/` goes public

| Where | What goes there | Who can see it |
|---|---|---|
| Private GitHub repo | The whole project (wiki, rules, notes, code) | Only you |
| Your VPS, outside the web folder | The whole project, if you want it there | Only you |
| The live website | Only `src/`, or its build folder such as `src/dist` | Everyone |

Why: `wiki/`, `raw/`, `rules/`, `wiki-system/`, `AGENTS.md`, `PROJECT.md` and `.git/` hold your notes, decisions,
sources and history. They are for you and your AI agents, not for visitors. If the
web server or host publishes the whole project, anyone can open
`yoursite.com/wiki/status.md` or download your history from `yoursite.com/.git/`.

How:
- Vercel, Netlify, Cloudflare Pages: set Root Directory to `src` (or the build folder).
- VPS: point the web server root at `src/dist`, never at the project folder, and block
  hidden files (nginx: `location ~ /\. { deny all; }`). Or upload only the build:
  `rsync -av --delete src/dist/ user@server:/var/www/site/`
- Never `git clone` the project into a public web folder such as `/var/www/html`.

Check after each deploy: `yoursite.com/AGENTS.md`, `/wiki/index.md`, `/.git/config` and
`/.env` must all return 404 or 403.
