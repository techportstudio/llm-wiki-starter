# FAQ

Short answers. Details are in the [README](README.md).

## Basics

**Is a project linked to anything outside it?**
No. The kit is a template that copies into each new project, and each project is
self-contained. If you keep a separate knowledge base, it can read a project's wiki from
outside (read-only); the project itself needs no setting for that and sends nothing.

**How does this relate to Karpathy's LLM wiki?**
Each project follows it: `raw/` sources, an AI-kept `wiki/`, an index, a log and the rules
in `wiki-system/WIKI.md` (the schema), reached from `AGENTS.md`.

**What is filled in at the start?**
`wiki-system/` (the wiki system's rules, scripts and its ingest skill) and the project's own
starters: a short `AGENTS.md`, `rules/`, `skills/`, and an overview page `wiki/overview.md`. The wiki pages start empty.

## How do I…

**…start a new project with the kit?**
Clone the kit once with `git clone`. Then, from the kit folder, run
`scripts/new-project --name my-site --type web-app --owner "Your Name" --git`.
Open the new folder in Claude Code, Codex or Gemini.

**…set it up the first time on a computer?**
Clone the kit with `git clone`. Projects created with `--git` get the secret check
automatically. For any other project, Claude Code reminds you, and
`wiki-system/scripts/setup-security --install-pre-commit` turns it on.

**…use the kit on a project I started without it?**
Run `scripts/adopt-project ../my-app` from the kit. It shows a preview first, then adds the
kit's files (with git: on a new branch). Your code, structure and history stay as they are.
If a reserved name such as `config.yaml` or `rules/` is already taken, it writes nothing and
tells you your options. See "Bringing in a project started without the kit" in the README.

**…upgrade a project made with an older kit?**
Run `git pull` in the kit. Then run `scripts/upgrade-project ../my-project` to see a preview,
and add `--apply` to do it. Your edited files are kept. The new version is saved as `.kit-new`.
Files the kit no longer ships are removed only if you never edited them (backed up first).
Since 0.6.0 only `wiki-system/` and the memory templates follow the kit; your own files
(`AGENTS.md`, `rules/`, ...) are never touched. Moving a project to 0.6.0 keeps
every line you added, at the end of the new file, for you to place.

**…continue tomorrow, in another tool or on another computer?**
Ask the AI to update the handoff, then commit and push. Next time, open or clone the project.

**…check that everything is set up correctly?**
Run `wiki-system/scripts/doctor`. It lists what is fine and what needs attention.

**…mark a lesson that could help other projects?**
Write it in `wiki/lessons.md` with `shareable: yes`, in neutral words: no voice, code or private
details. The project sends nothing; you decide if and where it is shared.

**…add a skill?**
Your own goes in `skills/own/<name>/SKILL.md`. A downloaded one goes in
`skills/github/<name>/`, marked reviewed in `skills/github/README.md`. Then run
`wiki-system/scripts/sync-skills`.

**…change a decision?**
Tell the AI what changed. It shows you the new entry, and after your yes it adds it and marks
the old one superseded.

**…add a task?**
Run `wiki-system/scripts/task add "text"`, or just ask the AI. Mark one finished with `wiki-system/scripts/task done T-001`.

**…remove a skill?**
Delete its folder from `skills/own/` or `skills/github/`, plus its row in the table, and run
`wiki-system/scripts/sync-skills`. The copies in `.claude/skills/` and `.agents/skills/` are removed too.

**…run the scripts on Windows?**
Use Git Bash. If `python3` is not found, run `wiki-system/scripts/py scripts/<name>`.

## Where does it go?

**What is `wiki-system/`, and can I change it?**
The wiki system itself: its rulebook (`WIKI.md`), memory safety, prompts, templates, its own
skill and its scripts. It is the same in every project and only a kit upgrade changes it; AI
tools are blocked from editing it, and nothing about your project goes there. Your project's
overview is `wiki/overview.md` (stack, architecture, where code, images and files live, how
to run it); its rules, style and skills go in `rules/` and `skills/`. The wiki system governs only the memory (`wiki/`, `raw/`) and never overrides
them; only its memory safety rules (no deleting memory, no secrets in memory) always apply.

**Rules, decisions or skills?**
The project's rules (`rules/`) are limits. Decisions (`wiki/decisions.md`) are this project's choices.
Skills (`skills/`) are reusable how-to recipes.

**Can a project rule change how the memory works?**
No. The two never cover the same thing: `wiki-system/` governs only the memory (`wiki/`,
`raw/`, log, handoff, decisions), and the project's `rules/` govern only the project (code,
design, style, workflow, git, release). If a project rule tries to change the memory, the AI
follows `wiki-system/` and tells you.

**When is the memory written?**
On events, not on a timer: a new source (summary, related pages, index, log), a decision you
confirm, a good answer you agree to keep, and the handoff at session end or before switching
tools. Lint is run by the AI from time to time and after large ingests; the monthly cleanup
is suggested at session start when it is due. Nothing is written at session start.

**A rule just for this project?**
`rules/owner-rules.md`, under "Project-specific rules". The AI proposes it, and you approve it.

**My decisions?**
`wiki/decisions.md`, written only after you confirm the draft and its scope.

**A skill from GitHub?**
`skills/github/<name>/`. Add its row in `skills/github/README.md` and mark it reviewed. It then
loads in Claude Code, Codex and Gemini. Your own skills go in `skills/own/<name>/`.

**A client's brief, brand guide or images?**
Things to read go in `raw/` (private ones in `raw/private/`). Files the site uses, such as a
logo or photos, go where `wiki/overview.md` says (`src/assets/` by default).

**Is a source the same as a skill?**
No. A source is information about this project. A skill is a method you can reuse anywhere.

## How the AI works

**What does it do alone, and what does it ask first?**
It updates tasks, log, handoff and summaries on its own. It asks before decisions, deleting,
deploying, spending, changing `rules/` or `skills/`, sending anything out, commit, push and merge.

**Commit, push, pull, merge, deploy?**
Commit saves locally. Push sends to GitHub. Pull gets the latest. Merge adds a branch to `main`.
Deploy puts the project live. Each one needs your OK.

**Will it guess?**
It says "I'm guessing" instead of stating a guess as fact, and keeps working.

**I said "no white here" once. Is white banned everywhere?**
No. It becomes a decision only after you confirm it and its scope.

**How does it find things?**
It reads `AGENTS.md`, `wiki-system/WIKI.md` (how the memory works), `wiki/overview.md` (the
project at a glance), the handoff, the tasks and `wiki/index.md`,
then only the pages it needs.

**Can something get lost?**
Only what was never written down. Say "record this" for anything important.

**Can the AI delete what is in the wiki?**
No. The commit check blocks any commit that deletes a wiki page, decision, lesson, task,
source or log entry, or changes a file in `raw/`, whichever AI tool makes it. In Claude Code
the edit is blocked even before that. Old entries are only moved to `wiki/archive/` by
`wiki-system/scripts/cleanup`, after your OK. If you really want something deleted, you commit it
yourself with `WIKI_GUARD_OWNER_OK=1 git commit`.

**I use Claude, Codex and Gemini on one project. Can I see which one did what?**
Yes. Every entry says who wrote it (`By: Codex (gpt-5), 2026-12-09`), changes add a
`Changed:` line, log headings end with the tool, and commits carry an `AI-Tool:` line.
Each AI writes its own name, so treat it as a statement; Git history is the check.

**Why don't I get reminders in Codex or Gemini?**
The automatic reminders run only in Claude Code. In other tools, run `wiki-system/scripts/doctor`.

**Another AI tool or computer?**
Push the project to its own private repo, clone it there and open it. `AGENTS.md` leads the way.

## Safety

**I committed a key by mistake. What now?**
Revoke the key with the provider right away and create a new one, kept only in `.env`.
Deleting it from Git history isn't enough on its own. Follow `rules/incident.md` step by step.

## Upkeep

**Will files grow too big?**
No. Sessions load only the latest parts, and the monthly `wiki-system/scripts/cleanup` archives the rest.

**Kit updates for an old project?**
Run `scripts/upgrade-project` from the kit. It shows a preview first and never overwrites your edits.

**Do the tests cost anything?**
No. They run free on GitHub, without any AI.
