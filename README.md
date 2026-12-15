# LLM Wiki Starter Kit (v0.10.1)

A project template that gives your AI a lasting memory for each project. Claude, Codex and
Gemini read the same `AGENTS.md` and `wiki/`, so any of them continues where the last
session stopped.

## Based on Karpathy's LLM wiki, with additions
The memory follows [Andrej Karpathy's LLM wiki pattern](https://gist.github.com/karpathy/442a6bf555914893e9891c11519de94f):
source originals in `raw/`, a wiki the AI maintains (`wiki/index.md` catalog, overview,
entity, concept, comparison and synthesis pages) and three workflows: ingest, query, lint.
The kit adds what working on real projects needs:
- **Session continuity:** handoff, tasks, log, decisions and lessons, loaded at session start.
- **Several AI tools:** one entry file for Claude, Codex and Gemini; every entry says which
  tool and model wrote it.
- **Two rule sets that never mix:** `wiki-system/` governs only the memory; the project's own
  `rules/`, `skills/` and decisions govern the code, design and workflow.
- **Safety:** secrets stay out of Git and memory, the AI asks before deleting, committing or
  pushing, and a commit check blocks deleting anything from the memory.
- **Existing projects:** bring one in without changing its code (`scripts/adopt-project`),
  and keep projects current with `scripts/upgrade-project`.

## Why it matters
Without it, every chat starts from zero, notes scatter, and switching tools loses context.
With it, the project explains itself to any AI, facts trace back to their sources, and
nothing the AI learned is lost.

## Start
```bash
./scripts/new-project --name "my-app" --type "web-app" --owner "Your Name" --git
```
Needs Bash and Python 3.8+. Every folder and file: [STRUCTURE.md](STRUCTURE.md). Changes per
version: [CHANGELOG.md](CHANGELOG.md).
