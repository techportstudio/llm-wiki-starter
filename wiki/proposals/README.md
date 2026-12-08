# Proposals

Two kinds of proposal file live here:

1. **Protected change**: a change to `rules/` or `skills/`. Name it
   `YYYY-MM-DD-change-<slug>.md`. It states what, why, evidence, the exact diff or text,
   and status (`proposed`, `approved`, `rejected`, `applied`). The owner approves, then
   applies it. Keep rejected proposals for history.
2. **Upward proposal** for the central Second Brain inbox, in its format:
   - a lesson: `scripts/new-lesson --title "..."`
   - registering this project: `scripts/register-project`

   Both create `YYYY-MM-DD-<project>-<slug>.md` here with TODOs to fill in and a privacy
   checklist. No project voice, code or private details. When it is finished, run
   `scripts/send-upward <file>`, which checks it and copies it to the inbox. The copy
   here stays as the project's record.
