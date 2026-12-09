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
[ ! -e scripts/new-project ] && [ ! -e scripts/upgrade-project ] && [ ! -e .github ] && [ ! -e tests ] && [ ! -e CHANGELOG.md ] && [ ! -e FAQ.md ] && [ ! -e STRUCTURE.md ] || fail "kit-only files copied"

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

echo; echo "ALL SMOKE TESTS PASSED"
