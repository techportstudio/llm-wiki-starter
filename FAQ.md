# FAQ

Short answers. Details are in the [README](README.md).

## Basics

**Kit or Second Brain?**
The kit is a template that copies into each new project. The Second Brain is one private repo
that collects reviewed lessons from all projects. Nothing comes back down from it.

**How does this relate to Karpathy's LLM wiki?**
Each project follows it: `raw/` sources, an AI-kept `wiki/`, an index, a log and `AGENTS.md`.

**What is filled in at the start?**
`AGENTS.md`, `rules/`, the scripts and one example skill. The wiki pages start empty.

## How do I…

**…start a new project with the kit?**
Clone the kit once with `git clone`. Then, from the kit folder, run
`scripts/new-project --name my-site --type web-app --owner "Your Name" --git`.
Open the new folder in Claude Code, Codex or Gemini.

**…set it up the first time on a computer?**
Run `scripts/link-second-brain "C:/.../second-brain/inbox"` once. Projects created with `--git`
get the secret check automatically. For any other project, Claude Code reminds you, and
`scripts/setup-security --install-pre-commit` turns it on.

**…use the kit on a project I started without it?**
There is no import command. Create a kit project with `scripts/new-project`, move your code
into its `src/` folder, put briefs and notes in `raw/`, and ask the AI to ingest them.

**…upgrade a project made with an older kit?**
Run `git pull` in the kit. Then run `scripts/upgrade-project ../my-project` to see a preview,
and add `--apply` to do it. Your edited files are kept. The new version is saved as `.kit-new`.

**…continue tomorrow, in another tool or on another computer?**
Ask the AI to update the handoff, then commit and push. Next time, open or clone the project.

**…check that everything is set up correctly?**
Run `scripts/doctor`. It lists what is fine and what needs attention.

**…send a lesson or tool to the Second Brain?**
Run `scripts/new-lesson` or `scripts/new-entry --type tool|code|source`. Fill in the TODOs,
tick the checklist, then run `scripts/send-upward <file>`.

**…add a skill?**
Your own goes in `skills/own/<name>/SKILL.md`. A downloaded one goes in
`skills/github/<name>/`, marked reviewed in `skills/github/README.md`. Then run
`scripts/sync-skills`.

**…change a decision?**
Tell the AI what changed. It shows you the new entry, and after your yes it adds it and marks
the old one superseded.

**…add a task?**
Run `scripts/task add "text"`, or just ask the AI. Mark one finished with `scripts/task done T-001`.

**…remove a skill?**
Delete its folder from `skills/own/` or `skills/github/`, plus its row in the table, and run
`scripts/sync-skills`. The copies in `.claude/skills/` and `.agents/skills/` are removed too.

**…run the scripts on Windows?**
Use Git Bash. If `python3` is not found, run `scripts/py scripts/<name>`.

## Where does it go?

**Rules, decisions or skills?**
Rules (`rules/`) are limits. Decisions (`wiki/decisions.md`) are this project's choices.
Skills (`skills/`) are reusable how-to recipes.

**A rule just for this project?**
`rules/owner-rules.md`, under "Project-specific rules". The AI proposes it, and you approve it.

**My decisions?**
`wiki/decisions.md`, written only after you confirm the draft and its scope.

**A skill from GitHub?**
`skills/github/<name>/`. Add its row in `skills/github/README.md` and mark it reviewed. It then
loads in Claude Code, Codex and Gemini. Your own skills go in `skills/own/<name>/`.

**A client's brief, brand guide or images?**
Things to read go in `raw/` (private ones in `raw/private/`). Files the site uses, such as a
logo or photos, go in `src/`.

**Is a source the same as a skill?**
No. A source is information about this project. A skill is a method you can reuse anywhere.

## How the AI works

**What does it do alone, and what does it ask first?**
It updates tasks, log, handoff and summaries on its own. It asks before decisions, deleting,
deploying, spending, changing `rules/` or `skills/`, sending upward, commit, push and merge.

**Commit, push, pull, merge, deploy?**
Commit saves locally. Push sends to GitHub. Pull gets the latest. Merge adds a branch to `main`.
Deploy puts the project live. Each one needs your OK.

**Will it guess?**
It says "I'm guessing" instead of stating a guess as fact, and keeps working.

**I said "no white here" once. Is white banned everywhere?**
No. It becomes a decision only after you confirm it and its scope.

**How does it find things?**
It reads `AGENTS.md`, the handoff, the tasks and `wiki/index.md`, then only the pages it needs.

**Can something get lost?**
Only what was never written down. Say "record this" for anything important.

**Why don't I get reminders in Codex or Gemini?**
The automatic reminders run only in Claude Code. In other tools, run `scripts/doctor`.

**Another AI tool or computer?**
Push the project to its own private repo, clone it there and open it. `AGENTS.md` leads the way.

## Second Brain

**Is it linked automatically?**
Yes, after you run `scripts/link-second-brain` once per computer.

**What goes up?**
Only drafts you review: the registration, lessons, tools, code descriptions and sources.
Code itself and rules never go up.

**Why isn't sending automatic?**
A scan can't spot client names. You tick the privacy checklist.

**How do I know a draft is waiting?**
Claude Code reminds you. `scripts/doctor` lists them too.

## Safety

**I committed a key by mistake. What now?**
Revoke the key with the provider right away and create a new one, kept only in `.env`.
Deleting it from Git history isn't enough on its own. Follow `rules/incident.md` step by step.

## Upkeep

**Will files grow too big?**
No. Sessions load only the latest parts, and the monthly `scripts/cleanup` archives the rest.

**Kit updates for an old project?**
Run `scripts/upgrade-project` from the kit. It shows a preview first and never overwrites your edits.

**Do the tests cost anything?**
No. They run free on GitHub, without any AI.
