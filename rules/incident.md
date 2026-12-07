# Incident response: exposed secret (PROTECTED)

Act in this order. Never print the secret value at any step.

1. **Stop**: halt the task. Tell the owner which service and where it was exposed
   (file, commit, log, chat), not the value.
2. **Revoke** the key at the provider immediately. The owner does this or approves it.
3. **Rotate**: create a new key, put it only in `.env`, confirm the app works.
4. **Purge history** if it reached Git: with owner approval, use `git filter-repo`
   to remove it, then force-push and ask collaborators to re-clone.
   Revocation in step 2 matters most; purging does not undo copies already made.
5. **Check** forks, CI logs, caches and backups for other copies.
6. **Log** in `wiki/log.md` as `incident`: date, service, where, actions taken.
   Write the service name and key fingerprint/last 4 characters at most.
7. **Lesson**: add to `wiki/lessons.md` and propose a control in `wiki/proposals/`.
