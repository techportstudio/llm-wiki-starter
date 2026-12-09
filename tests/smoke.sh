#!/usr/bin/env bash
# Smoke test for the kit: creates a project in a temp folder and runs every script.
# Run locally with: bash tests/smoke.sh   (also run by .github/workflows/test.yml)
set -euo pipefail
KIT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
export LLM_WIKI_SETTINGS="$TMP/settings"
PY="bash $KIT/scripts/py"
step() { echo; echo "== $*"; }
native() { if command -v cygpath >/dev/null 2>&1; then cygpath -m "$1"; else echo "$1"; fi; }
fail() { echo "FAIL: $*" >&2; exit 1; }

step "new-project"
bash "$KIT/scripts/new-project" --name smoke --type web-app --owner Tester --dest "$TMP/p" --git
cd "$TMP/p"
grep -q 'kit_version' config.yaml || fail "config.yaml missing kit_version"
grep -rq '{{PROJECT_NAME}}' AGENTS.md config.yaml && fail "placeholders not filled"
grep -rqiI -e 'second.brain' -e 'central_inbox' -e 'send-upward' . --exclude-dir=.git && fail "project mentions an outside knowledge base"
ls wiki/proposals/ | grep -qv '^README.md$' && fail "unexpected draft in wiki/proposals"
[ -f .claude/skills/ingest-source/SKILL.md ] || fail "Claude skill not synced"
cmp -s .git/hooks/pre-commit scripts/hooks/pre-commit || fail "pre-commit check not installed by --git"
[ -f .agents/skills/ingest-source/SKILL.md ] || fail "Codex/Gemini skill not synced"
[ ! -e scripts/new-project ] && [ ! -e scripts/upgrade-project ] && [ ! -e scripts/adopt-project ] && [ ! -e .github ] && [ ! -e tests ] && [ ! -e CHANGELOG.md ] && [ ! -e FAQ.md ] && [ ! -e STRUCTURE.md ] || fail "kit-only files copied"

step "lint, index, digest, search, doctor"
out="$($PY scripts/lint)"; grep -q ' 0 error(s), 0 warning(s)' <<<"$out" || fail "lint on a new project: $out"
cp wiki/lessons.md "$TMP/lessons.bak"
printf '\n## L-0009 | Bad lesson\n- Date: 2026-12-09 | Tag: maybe\n- Lesson: x\n- shareable: perhaps\n' >> wiki/lessons.md
out="$($PY scripts/lint)"; grep -q 'L-0009: missing Evidence' <<<"$out" && grep -q "shareable 'perhaps'" <<<"$out" || fail "lint entry checks: $out"
mv "$TMP/lessons.bak" wiki/lessons.md
$PY scripts/build-index >/dev/null
$PY scripts/digest >/dev/null
$PY scripts/search handoff >/dev/null || true
$PY scripts/doctor > doctor.txt || true
grep -q 'placeholders filled' doctor.txt || fail "doctor: placeholders"
grep -q 'approved skills loaded' doctor.txt || fail "doctor: skills"

step "tasks and cleanup"
out="$($PY scripts/task add "first task")"; grep -q 'T-001' <<<"$out" || fail "task add"
$PY scripts/task done T-001 >/dev/null
bash scripts/cleanup >/dev/null
bash scripts/cleanup --apply >/dev/null
grep -q 'Monthly cleanup' wiki/log.md || fail "cleanup not logged"

step "session-memory hooks"
export CLAUDE_PROJECT_DIR="$(native "$TMP/p")"
out="$(echo '{"session_id":"t"}' | $PY scripts/hooks/session-memory start)"; grep -q '# Project memory: smoke' <<<"$out" || fail "start hook"
mv .git/hooks/pre-commit "$TMP/pc.bak"
out="$(echo '{"session_id":"t"}' | $PY scripts/hooks/session-memory start)"; grep -q 'Secret check not installed' <<<"$out" || fail "no reminder for missing secret check"
mv "$TMP/pc.bak" .git/hooks/pre-commit
echo '{"session_id":"t"}' | $PY scripts/hooks/session-memory stop >/dev/null
echo '{"session_id":"t"}' | $PY scripts/hooks/session-memory end >/dev/null

step "path protection"
printf '{"tool_name":"Edit","tool_input":{"file_path":"%s/rules/safety.md"}}' "$(native "$TMP/p")" | $PY scripts/hooks/protect-paths 2>/dev/null && fail "rules/ not protected" || true
grep -q 'protect-paths' .claude/settings.json || fail "protect-paths not on by default"
hook() { $PY scripts/hooks/protect-paths 2>/dev/null; }
printf '{"tool_name":"Edit","tool_input":{"file_path":"%s/wiki/decisions.md","old_string":"## D-0001 | X\\n- y","new_string":"- y"}}' "$(native "$TMP/p")" | hook && fail "edit removing a decision not blocked" || true
printf '{"tool_name":"Edit","tool_input":{"file_path":"%s/wiki/decisions.md","old_string":"## D-0001 | X\\n- Status: active","new_string":"## D-0001 | X\\n- Status: dropped"}}' "$(native "$TMP/p")" | hook || fail "status change blocked"
printf '{"tool_name":"Bash","tool_input":{"command":"git commit --no-verify -m x"}}' | hook && fail "--no-verify not blocked" || true
printf '{"tool_name":"Bash","tool_input":{"command":"WIKI_GUARD_OWNER_OK=1 git commit -m x"}}' | hook && fail "owner override not blocked for the agent" || true
printf '{"tool_name":"Bash","tool_input":{"command":"rm -f wiki/lessons.md"}}' | hook && fail "rm in wiki/ not blocked" || true
printf '{"tool_name":"Bash","tool_input":{"command":"ls wiki/ && git status"}}' | hook || fail "harmless command blocked"

step "who wrote it (provenance)"
$PY scripts/task add "provenance task" --by "Codex (gpt-5)" >/dev/null
grep -q 'provenance task (added .* by Codex (gpt-5))' wiki/tasks.md || fail "task --by not recorded"
tid="$(grep -o 'T-[0-9]* provenance task' wiki/tasks.md | cut -d' ' -f1)"
$PY scripts/task done "$tid" --by "Claude Code (Opus 5.5)" >/dev/null
grep -q "(done .* by Claude Code (Opus 5.5))" wiki/tasks.md || fail "task done --by not recorded"
printf '\n## L-0005 | No author\n- Date: 2026-12-09 | Evidence: x | Tag: VERIFIED\n- Lesson: y\n- shareable: no\n' >> wiki/lessons.md
out="$($PY scripts/lint)"; grep -q "wiki/lessons.md: no 'By'" <<<"$out" || fail "lint: missing By not reported: $out"
sed -i.bak 's/^- Lesson: y$/- By: Gemini CLI (gemini-3), 2026-12-09\n- Lesson: y/' wiki/lessons.md && rm -f wiki/lessons.md.bak
out="$($PY scripts/lint)"; grep -q "no 'By'" <<<"$out" && fail "lint: By present but still reported: $out" || true

step "commit guard (nothing in the memory is deleted)"
g() { git -c user.name=t -c user.email=t@t "$@"; }
mkdir -p raw && echo "brief" > raw/brief.txt
g add -A && g commit -qm "base" || fail "base commit blocked"
printf '\n## D-0001 | Keep\n- Date: 2026-12-09 | Decided by: owner | Status: active\n' >> wiki/decisions.md
g commit -qam "add decision" || fail "adding a decision blocked"
sed -i.bak '/^## D-0001 | Keep$/d' wiki/decisions.md && rm -f wiki/decisions.md.bak
g commit -qam "drop decision" 2>/dev/null && fail "deleting a decision was committed" || true
g checkout -q -- wiki/decisions.md
echo "changed" >> raw/brief.txt; g commit -qam "edit raw" 2>/dev/null && fail "raw/ change was committed" || true
g checkout -q -- raw/brief.txt
g rm -q wiki/catalog.md; g commit -qm "delete page" 2>/dev/null && fail "deleting a wiki page was committed" || true
g reset -q HEAD wiki/catalog.md; g checkout -q -- wiki/catalog.md
head="$(grep -m1 '^## \[' wiki/log.md)"; mkdir -p wiki/archive
printf '# Log archive\n\n%s\n' "$head" > wiki/archive/log-test.md
grep -vF "$head" wiki/log.md > "$TMP/log.tmp" && cat "$TMP/log.tmp" > wiki/log.md
g add -A && g commit -qm "move old log entry to archive" || fail "moving a log entry to archive blocked"
sed -i.bak '/^## L-0005 /d' wiki/lessons.md && rm -f wiki/lessons.md.bak
WIKI_GUARD_OWNER_OK=1 g commit -qam "owner deletes a lesson" || fail "owner override did not work"

step "upgrade-project on a current project"
cd "$KIT"
out="$($PY scripts/upgrade-project "$TMP/p")"; grep -q 'Already up to date' <<<"$out" || fail "upgrade on current version: $out"

LINKED=897ae3c7bca4003e7a5646119a041c518be1a810  # kit v0.4.6, the last kit that linked projects to an outside inbox
if git -C "$KIT" cat-file -e "$LINKED^{commit}" 2>/dev/null; then
  step "upgrade-project from v0.4.6 removes the inbox link"
  git -C "$KIT" worktree add -q "$TMP/kit046" "$LINKED"
  mkdir -p "$TMP/ext/inbox"
  bash "$TMP/kit046/scripts/new-project" --name linked --dest "$TMP/linked" --inbox "$TMP/ext/inbox" >/dev/null
  git -C "$KIT" worktree remove --force "$TMP/kit046"
  grep -q 'central_inbox' "$TMP/linked/config.yaml" || fail "v0.4.6 project not linked (test setup)"
  echo "my lesson" > "$TMP/linked/scripts/new-lesson.note"
  printf '\n# my tweak\n' >> "$TMP/linked/scripts/send-upward"
  $PY scripts/upgrade-project "$TMP/linked" --apply >/dev/null
  grep -q 'central_inbox' "$TMP/linked/config.yaml" && fail "central_inbox not removed"
  grep -q 'kit_version' "$TMP/linked/config.yaml" || fail "config.yaml damaged"
  [ -f "$TMP/linked/.kit-backup/$(date +%Y-%m-%d)/config.yaml" ] || fail "config.yaml not backed up"
  for f in link-second-brain register-project new-lesson new-entry _upward.sh; do
    [ ! -e "$TMP/linked/scripts/$f" ] || fail "scripts/$f not removed"
    [ -f "$TMP/linked/.kit-backup/$(date +%Y-%m-%d)/scripts/$f" ] || fail "scripts/$f not backed up"
  done
  [ -f "$TMP/linked/scripts/send-upward" ] || fail "edited send-upward was removed"
  [ -f "$TMP/linked/scripts/new-lesson.note" ] || fail "owner file removed"
  ls "$TMP/linked/wiki/proposals/"*-register.md >/dev/null || fail "owner draft removed"
  out="$(cd "$TMP/linked" && $PY scripts/doctor || true)"; grep -qi 'inbox' <<<"$out" && fail "doctor still checks the inbox"
  out="$($PY scripts/upgrade-project "$TMP/linked")"; grep -q 'Already up to date' <<<"$out" || fail "second upgrade not idempotent: $out"
else
  echo "(kit history not available; skipping the v0.4.6 upgrade test)"
fi

V050=6e092ed   # kit v0.5.0: an upgrade must not overwrite memory pages, and must pass the commit guard
if git -C "$KIT" cat-file -e "$V050^{commit}" 2>/dev/null; then
  step "upgrade-project from v0.5.0 passes the commit guard"
  git -C "$KIT" worktree add -q "$TMP/kit050" "$V050"
  bash "$TMP/kit050/scripts/new-project" --name v050 --dest "$TMP/v050" --git >/dev/null
  git -C "$KIT" worktree remove --force "$TMP/kit050"
  ( cd "$TMP/v050" && git add -A && git -c user.name=t -c user.email=t commit -qm base )
  $PY scripts/upgrade-project "$TMP/v050" --apply >/dev/null
  [ -f "$TMP/v050/wiki/log.md.kit-new" ] || fail "memory page log.md was overwritten instead of .kit-new"
  grep -q '^## \[.*\] setup | Project created from starter kit$' "$TMP/v050/wiki/log.md" || fail "original log heading changed"
  ( cd "$TMP/v050" && cp scripts/hooks/pre-commit .git/hooks/pre-commit && git add -A &&
    git -c user.name=t -c user.email=t commit -qm upgrade ) || fail "upgrade commit blocked by the guard"
fi

OLD=e3761b7   # kit v0.3.0
if git -C "$KIT" cat-file -e "$OLD^{commit}" 2>/dev/null; then
  step "upgrade-project from v0.3.0 with owner edits"
  git -C "$KIT" worktree add -q "$TMP/oldkit" "$OLD"
  bash "$TMP/oldkit/scripts/new-project" --name legacy --dest "$TMP/legacy" >/dev/null
  git -C "$KIT" worktree remove --force "$TMP/oldkit"
  printf '\n## D-0001 | Keep me\n- Status: active\n' >> "$TMP/legacy/wiki/decisions.md"
  mkdir -p "$TMP/legacy/src" && echo "app" > "$TMP/legacy/src/app.js"
  $PY scripts/upgrade-project "$TMP/legacy" --apply >/dev/null
  NEW="$(grep -o 'kit_version: "[^"]*"' config.yaml)"
  grep -q "$NEW" "$TMP/legacy/config.yaml" || fail "legacy project not upgraded"
  grep -q 'D-0001 | Keep me' "$TMP/legacy/wiki/decisions.md" || fail "owner decision lost"
  [ -f "$TMP/legacy/wiki/decisions.md.kit-new" ] || fail "edited file not kept as .kit-new"
  [ "$(cat "$TMP/legacy/src/app.js")" = "app" ] || fail "src/ touched"
  [ -f "$TMP/legacy/scripts/sync-skills" ] || fail "new script not added"
  out="$($PY scripts/upgrade-project "$TMP/legacy")"; grep -q 'Already up to date' <<<"$out" || fail "second upgrade not idempotent"
else
  echo "(kit history not available; skipping the v0.3.0 upgrade test)"
fi

step "adopt-project: an existing project gets the kit, its own files untouched"
cd "$KIT"
A="$TMP/existing"; mkdir -p "$A/lib" "$A/scripts"
ag() { git -C "$A" -c user.name=t -c user.email=t "$@"; }
echo '{"name":"existing"}' > "$A/package.json"; echo 'x=1' > "$A/lib/a.js"; echo 'echo build' > "$A/scripts/build"
printf 'node_modules/\nbuild/\n' > "$A/.gitignore"; echo '# Existing app' > "$A/README.md"
ag init -q && ag add -A && ag commit -qm init
before="$( cd "$A" && for f in package.json lib/a.js scripts/build README.md; do git hash-object "$f"; done )"
out="$($PY scripts/adopt-project "$A" --owner Tester)"; grep -q 'preview' <<<"$out" || fail "adopt preview: $out"
[ ! -e "$A/config.yaml" ] && [ -z "$(ag status --porcelain)" ] || fail "adopt preview wrote files"
out="$($PY scripts/adopt-project "$A" --owner Tester --apply)" || fail "adopt apply: $out"
after="$( cd "$A" && for f in package.json lib/a.js scripts/build README.md; do git hash-object "$f"; done )"
[ "$before" = "$after" ] || fail "adopt changed a project file"
[ "$(ag branch --show-current)" = "kit-adopt" ] || fail "adopt not on its own branch"
[ -z "$(ag status --porcelain)" ] || fail "adopt left uncommitted files: $(ag status --porcelain)"
[ ! -e "$A/.gitattributes" ] && [ ! -e "$A/src" ] || fail "adopt added .gitattributes or src/"
grep -q '^build/$' "$A/.gitignore" && grep -q 'adopt-project' "$A/.gitignore" && ! grep -q '^dist/$' "$A/.gitignore" || fail "adopt .gitignore block"
grep -q 'adopted: "' "$A/config.yaml" && grep -q 'kit_version' "$A/config.yaml" || fail "adopt config.yaml"
grep -q '| Project adopted into starter kit | scripts/adopt-project' "$A/wiki/log.md" || fail "adopt not logged"
out="$($PY "$A/scripts/lint")"; grep -q ' 0 error(s)' <<<"$out" || fail "lint on adopted project: $out"
out="$($PY scripts/adopt-project "$A" 2>&1)" && fail "adopting twice allowed" || true
grep -q 'upgrade-project' <<<"$out" || fail "second adopt message: $out"
out="$($PY scripts/upgrade-project "$A")"; grep -q 'Already up to date' <<<"$out" || fail "upgrade of adopted project: $out"
grep -q 'README.md' <<<"$out" && fail "upgrade touches an adopted project's README" || true

step "adopt-project stops on reserved paths and writes nothing"
for taken in config.yaml CLAUDE.md raw/notes.txt rules/x.md .claude/settings.json scripts/lint; do
  B="$TMP/taken"; rm -rf "$B"; mkdir -p "$B/$(dirname "$taken")"; echo own > "$B/$taken"
  out="$($PY scripts/adopt-project "$B" --apply)" && fail "adopt did not stop on $taken" || true
  grep -q 'Nothing was written' <<<"$out" || fail "adopt stop message for $taken: $out"
  [ "$(find "$B" -type f | wc -l | tr -d ' ')" = "1" ] || fail "adopt wrote files despite $taken"
done
C="$TMP/dirty"; mkdir -p "$C"; git -C "$C" init -q; echo x > "$C/a.txt"
$PY scripts/adopt-project "$C" --apply >/dev/null 2>&1 && fail "adopt allowed uncommitted changes" || true

step "adopt-project without git: added files listed for undo"
D="$TMP/nogit"; mkdir -p "$D"; echo 'print(1)' > "$D/main.py"
$PY scripts/adopt-project "$D" --apply >/dev/null || fail "adopt without git"
[ "$(cat "$D/main.py")" = "print(1)" ] && [ ! -e "$D/.gitignore" ] || fail "adopt without git touched project files"
grep -qx 'config.yaml' "$D/.kit-adopt-added.txt" && grep -qx 'wiki/log.md' "$D/.kit-adopt-added.txt" || fail "added-files list incomplete"
grep -qx 'main.py' "$D/.kit-adopt-added.txt" && fail "added-files list names a project file" || true

echo; echo "ALL SMOKE TESTS PASSED"
