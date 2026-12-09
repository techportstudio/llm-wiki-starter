# Project security (PROTECTED)

Starter defaults from the kit. They belong to this project: the owner may change them through a
proposal in `wiki/proposals/`. These rules govern the project (code, design, style, workflow,
git and release), never how the memory works (`wiki/`, `raw/`, log, handoff, decisions); that
is `wiki-system/`. Memory safety (S2, S3, S4, S9, no deleting memory) is the wiki system's and
lives in `wiki-system/safety.md`.

These are written POLICY. Which ones are also technically enforced is tracked in
`controls.md`. Do not describe a rule as enforced unless `controls.md` says so.

- **S1 Secret storage**: API keys live only in `.env` or a machine secret store. Never commit
  `.env` or key files.
- **S5 Packages**: installing external packages needs owner approval.
- **S6 Execution**: running untrusted or downloaded code needs owner approval.
- **S7 Incident response**: if a secret is exposed, follow `incident.md` at once.
- **S8 Destructive actions**: no deleting, deploying, spending money, committing, pushing,
  merging or rewriting Git history without the owner's explicit confirmation in the session.
