#!/usr/bin/env bash
# Smoke test for the kit: creates a project in a temp folder and runs every script.
# Run locally with: bash tests/smoke.sh   (also run by .github/workflows/test.yml)
set -euo pipefail
KIT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
export LLM_WIKI_SETTINGS="$TMP/settings"
unset LLM_WIKI_TERMINAL
PY="bash $KIT/wiki-system/scripts/py"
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
cmp -s .git/hooks/pre-commit wiki-system/scripts/hooks/pre-commit || fail "pre-commit check not installed by --git"
[ -f .agents/skills/ingest-source/SKILL.md ] || fail "Codex/Gemini skill not synced"
if [ "$(uname -s)" != "MINGW"* ] && [ "$(uname -s)" != "MSYS"* ]; then
  [ -L .claude/skills/ingest-source ] && [ -L .agents/skills/ingest-source ] || fail "skills should be symlinks on POSIX"
  [ "$(readlink .claude/skills/ingest-source)" = "../../wiki-system/skills/ingest-source" ] || fail "unexpected Claude symlink target"
  [ -z "$($PY wiki-system/scripts/sync-skills --check --quiet)" ] || fail "sync-skills not idempotent on symlinks"
  $PY wiki-system/scripts/sync-skills --copy --quiet
  [ ! -L .claude/skills/ingest-source ] && [ -f .claude/skills/ingest-source/.from-kit ] || fail "--copy fallback did not create copy"
  [ -z "$($PY wiki-system/scripts/sync-skills --copy --check --quiet)" ] || fail "--copy fallback not idempotent"
  $PY wiki-system/scripts/sync-skills --quiet
  [ -L .claude/skills/ingest-source ] || fail "sync-skills did not upgrade copy back to symlink"
fi
[ ! -e scripts ] && [ ! -e prompts ] && [ ! -e wiki/_templates ] && [ ! -e rules/safety.md ] && [ ! -e .github ] && [ ! -e tests ] && [ ! -e CHANGELOG.md ] && [ ! -e FAQ.md ] && [ ! -e STRUCTURE.md ] || fail "kit-only files copied"

grep -q 'wiki-system/WIKI.md' AGENTS.md && [ "$(wc -l < AGENTS.md)" -lt 50 ] || fail "AGENTS.md is not the short project file"
grep -qi 'smoke' wiki-system/WIKI.md wiki-system/*.md && fail "project text in the kit folder" || true
[ -f rules/security.md ] && [ -f wiki-system/safety.md ] || fail "security split missing"
grep -q '^@wiki/overview.md' CLAUDE.md && grep -q '^@wiki-system/WIKI.md' GEMINI.md && grep -q 'web-app' wiki/overview.md && [ ! -e PROJECT.md ] || fail "overview page or imports missing"

step "lint, index, digest, search, doctor"
out="$($PY wiki-system/scripts/lint)"; grep -q ' 0 error(s), 0 warning(s)' <<<"$out" || fail "lint on a new project: $out"
cp wiki/lessons.md "$TMP/lessons.bak"
printf '\n## L-0009 | Bad lesson\n- Date: 2026-12-09 | Tag: maybe\n- Lesson: x\n- shareable: perhaps\n' >> wiki/lessons.md
out="$($PY wiki-system/scripts/lint)"; grep -q 'L-0009: missing Evidence' <<<"$out" && grep -q "shareable 'perhaps'" <<<"$out" || fail "lint entry checks: $out"
mv "$TMP/lessons.bak" wiki/lessons.md
cp wiki/lessons.md "$TMP/lessons.bak"; cp wiki/log.md "$TMP/log.bak"
printf '\n## L-0010 | Kept inside\n- Date: 2026-12-11 | Evidence: x | Tag: VERIFIED\n- By: Tester (none), 2026-12-11\n- Lesson: y\n- shareable: never\n' >> wiki/lessons.md
printf '\n## [2026-12-11] change | Built the menu | Tester (none)\n' >> wiki/log.md
for i in $(seq 1 160); do echo "- line $i" >> wiki/log.md; done
out="$($PY wiki-system/scripts/lint)"; grep -q 'L-0010' <<<"$out" && fail "lint: shareable never or the change type flagged: $out"
grep -q 'wiki/log.md:.*lines (limit' <<<"$out" && fail "lint: long log reported as an error: $out"
grep -q 'heading not in' <<<"$out" && fail "lint: change log type not accepted: $out"
mv "$TMP/lessons.bak" wiki/lessons.md; mv "$TMP/log.bak" wiki/log.md
mkdir -p wiki/topics && printf -- '---\ntitle: Stripe\ntype: entity\nsummary: Payment provider chosen for checkout\nupdated: 2026-12-10\nsources: [SRC-0001]\n---\n# Stripe\n' > wiki/topics/stripe.md
out="$($PY wiki-system/scripts/build-index)"; grep -q '## Entities' <<<"$out" && grep -q 'Stripe](topics/stripe.md): Payment provider chosen for checkout (2026-12-10, 1 source(s))' <<<"$out" || fail "index catalog: $out"
out="$($PY wiki-system/scripts/lint)"; grep -q 'catalog is out of date' <<<"$out" || fail "lint did not see a stale index: $out"
rm wiki/topics/stripe.md
$PY wiki-system/scripts/build-index >/dev/null
$PY wiki-system/scripts/build-index --check >/dev/null || fail "index reported stale on a fresh project"
$PY wiki-system/scripts/digest >/dev/null
$PY wiki-system/scripts/search handoff >/dev/null || true
$PY wiki-system/scripts/doctor > doctor.txt || true
grep -q 'placeholders filled' doctor.txt || fail "doctor: placeholders"
grep -q 'approved skills loaded' doctor.txt || fail "doctor: skills"
grep -q 'index catalog up to date' doctor.txt && grep -q 'project overview present' doctor.txt || fail "doctor: guides and catalog"

step "tasks and cleanup"
out="$($PY wiki-system/scripts/task add "first task")"; grep -q 'T-001' <<<"$out" || fail "task add"
$PY wiki-system/scripts/task done T-001 >/dev/null
bash wiki-system/scripts/cleanup >/dev/null
bash wiki-system/scripts/cleanup --apply >/dev/null
grep -q 'Monthly cleanup' wiki/log.md || fail "cleanup not logged"

step "session-memory hooks"
export CLAUDE_PROJECT_DIR="$(native "$TMP/p")"
out="$(echo '{"session_id":"t"}' | $PY wiki-system/scripts/hooks/session-memory start)"; grep -q '# Project memory: smoke' <<<"$out" || fail "start hook"
grep -q 'Brief (wiki/brief.md) is empty' <<<"$out" && grep -q 'Active decisions (0' <<<"$out" && grep -q '^- Branch: ' <<<"$out" || fail "start hook: brief, decisions or git state missing: $out"
cp wiki/decisions.md "$TMP/dec.bak"; cp wiki/brief.md "$TMP/brief.bak"
printf '\n## D-0001 | Keep it private\n- Date: 2026-12-11 | Decided by: owner | Status: active\n- Scope: whole project\n\n## D-0002 | Old idea\n- Date: 2026-12-11 | Decided by: owner | Status: dropped (2026-12-11)\n\n## D-0003|Navy hero\n- Date: 2026-12-08 | Decided by: owner | Status: active\n- Scope: specific\n- Applies to: home page hero only\n' >> wiki/decisions.md
sed -i.bak 's/^- (owner to add: what this project is for.*/Hands-free voice chat next to the terminals./' wiki/brief.md && rm -f wiki/brief.md.bak
out="$(echo '{"session_id":"t"}' | $PY wiki-system/scripts/hooks/session-memory start)"
grep -q 'D-0001 Keep it private (scope: whole project)' <<<"$out" && ! grep -q 'D-0002' <<<"$out" || fail "start hook: active decisions wrong: $out"
grep -q 'D-0003 Navy hero (scope: specific: home page hero only)' <<<"$out" || fail "start hook: old Applies to format not read: $out"
grep -q 'Hands-free voice chat' <<<"$out" && ! grep -q 'is empty' <<<"$out" && ! grep -q 'none yet' <<<"$out" || fail "start hook: brief not shown: $out"
mv "$TMP/dec.bak" wiki/decisions.md; mv "$TMP/brief.bak" wiki/brief.md
mv .git/hooks/pre-commit "$TMP/pc.bak"
out="$(echo '{"session_id":"t"}' | $PY wiki-system/scripts/hooks/session-memory start)"; grep -q 'Secret check not installed' <<<"$out" || fail "no reminder for missing secret check"
mv "$TMP/pc.bak" .git/hooks/pre-commit
echo '{"session_id":"t"}' | $PY wiki-system/scripts/hooks/session-memory stop >/dev/null
step "session-memory: chat-only check (stop_hook: remind)"
sed -i.bak 's/stop_hook: quiet/stop_hook: remind/' config.yaml && rm -f config.yaml.bak
echo '{"session_id":"c"}' | $PY wiki-system/scripts/hooks/session-memory start >/dev/null
for i in $(seq 1 9); do echo '{"type":"user","message":{"role":"user","content":"hello"}}'; done > "$TMP/chat.jsonl"
echo '{"type":"user","message":{"content":[{"type":"tool_result","content":"x"}]}}' >> "$TMP/chat.jsonl"
for i in $(seq 1 9); do echo '{"type":"user","origin":{"kind":"task-notification"},"message":{"content":"<task-notification>"}}'; done > "$TMP/notes.jsonl"
tp="$(native "$TMP/chat.jsonl")"
out="$(printf '{"session_id":"c","transcript_path":"%s"}' "$tp" | $PY wiki-system/scripts/hooks/session-memory stop)"
grep -q 'a long conversation' <<<"$out" && grep -q '"block"' <<<"$out" || fail "chat-only check not asked: $out"
out="$(printf '{"session_id":"c","transcript_path":"%s"}' "$tp" | $PY wiki-system/scripts/hooks/session-memory stop)"
[ -z "$out" ] || fail "chat-only check asked twice: $out"
head -3 "$TMP/chat.jsonl" > "$TMP/short.jsonl"
echo '{"session_id":"d"}' | $PY wiki-system/scripts/hooks/session-memory start >/dev/null
out="$(printf '{"session_id":"d","transcript_path":"%s"}' "$(native "$TMP/short.jsonl")" | $PY wiki-system/scripts/hooks/session-memory stop)"
[ -z "$out" ] || fail "chat-only check on a short talk: $out"
echo '{"session_id":"e"}' | $PY wiki-system/scripts/hooks/session-memory start >/dev/null
out="$(printf '{"session_id":"e","transcript_path":"%s"}' "$(native "$TMP/notes.jsonl")" | $PY wiki-system/scripts/hooks/session-memory stop)"
[ -z "$out" ] || fail "chat-only check counted notifications as owner messages: $out"
echo '{"session_id":"c"}' | $PY wiki-system/scripts/hooks/session-memory end >/dev/null
echo '{"session_id":"t"}' | $PY wiki-system/scripts/hooks/session-memory end >/dev/null
[ -f .claude/state/last-start ] || fail "start hook left no last-start for doctor"

step "session-memory: ignored files are not unrecorded work"
printf 'appdata/\n' >> .gitignore && git add .gitignore && git -c user.email=t@t -c user.name=t commit -qm "ignore app data"
touch wiki/handoff.md; sleep 1
echo '{"session_id":"g"}' | $PY wiki-system/scripts/hooks/session-memory start >/dev/null
mkdir -p appdata src && echo x > appdata/app.db
out="$(echo '{"session_id":"g"}' | $PY wiki-system/scripts/hooks/session-memory stop)"
[ -z "$out" ] || fail "ignored app data counted as changed: $out"
echo y > src/new.py
out="$(echo '{"session_id":"h"}' | $PY wiki-system/scripts/hooks/session-memory stop)"
grep -q 'src/new.py' <<<"$out" && ! grep -q 'appdata' <<<"$out" || fail "changed file missed or ignored file shown: $out"
rm -rf appdata src/new.py
echo '{"session_id":"g"}' | $PY wiki-system/scripts/hooks/session-memory end >/dev/null

step "handoff size limit"
cp wiki/handoff.md "$TMP/handoff.bak"
for i in $(seq 1 45); do echo "- 2026-12-14 / tool: dated entry $i" >> wiki/handoff.md; done
out="$(echo '{"session_id":"s"}' | $PY wiki-system/scripts/hooks/session-memory start)"
grep -q 'The handoff is too long' <<<"$out" || fail "start hook: long handoff not reported: $out"
out="$(echo '{"session_id":"s"}' | $PY wiki-system/scripts/hooks/session-memory stop)"
grep -q 'too long' <<<"$out" && grep -q '"block"' <<<"$out" || fail "stop hook: long handoff not reported: $out"
$PY wiki-system/scripts/lint | grep -q 'wiki/handoff.md: .*Rewrite it' || fail "lint: long handoff not reported"
mv "$TMP/handoff.bak" wiki/handoff.md
echo '{"session_id":"s"}' | $PY wiki-system/scripts/hooks/session-memory end >/dev/null

step "session-memory: work committed during the session still counts"
touch wiki/handoff.md; sleep 1
echo '{"session_id":"m"}' | $PY wiki-system/scripts/hooks/session-memory start >/dev/null
mkdir -p src && echo z > src/committed.py && git add src/committed.py && git -c user.email=t@t -c user.name=t commit -qm "work"
out="$(echo '{"session_id":"m"}' | $PY wiki-system/scripts/hooks/session-memory stop)"
grep -q 'src/committed.py' <<<"$out" || fail "committed work missed: $out"
echo '{"session_id":"m"}' | $PY wiki-system/scripts/hooks/session-memory end >/dev/null
echo '{"session_id":"n"}' | $PY wiki-system/scripts/hooks/session-memory start >/dev/null
echo z2 > src/recorded.py; echo "- Done: recorded.py" >> wiki/handoff.md; sleep 1
git add src/recorded.py wiki/handoff.md && git -c user.email=t@t -c user.name=t commit -qm "work with handoff"
out="$(echo '{"session_id":"n"}' | $PY wiki-system/scripts/hooks/session-memory stop)"
! grep -q 'recorded.py' <<<"$out" || fail "work committed with its handoff update reported as unrecorded: $out"
echo '{"session_id":"n"}' | $PY wiki-system/scripts/hooks/session-memory end >/dev/null
touch wiki/handoff.md

step "setup-security: a file name starting with '-' cannot hide a key"
printf 'AKIA%s\n' ABCDEFGHIJKLMNOP > src/leak.txt; echo x > ./-dash.txt
out="$(bash wiki-system/scripts/setup-security || true)"; grep -q 'possible secret in src/leak.txt' <<<"$out" || fail "key hidden by a dash file name"
rm -f src/leak.txt ./-dash.txt

step "kit 0.8: quiet by default, the memory never interrupts project work"
sed -i.bak 's/stop_hook: remind/stop_hook: quiet/' config.yaml && rm -f config.yaml.bak
touch wiki/handoff.md; sleep 1
echo '{"session_id":"q"}' | $PY wiki-system/scripts/hooks/session-memory start >/dev/null
mkdir -p src && echo q > src/quiet.py
out="$(echo '{"session_id":"q"}' | $PY wiki-system/scripts/hooks/session-memory stop)"
[ -z "$out" ] || fail "quiet stop hook printed or blocked: $out"
grep -q 'src/quiet.py' .claude/state/handoff-missing.txt || fail "quiet stop hook left no note for the next start"
out="$(echo '{"session_id":"q2"}' | $PY wiki-system/scripts/hooks/session-memory start)"
grep -q 'src/quiet.py' <<<"$out" || fail "next start does not show the noted work: $out"
echo '{"session_id":"q"}' | $PY wiki-system/scripts/hooks/session-memory end >/dev/null
echo '{"session_id":"q2"}' | $PY wiki-system/scripts/hooks/session-memory end >/dev/null
rm -f src/quiet.py
before="$(git status --porcelain .claude .agents)"
echo '{"session_id":"w"}' | $PY wiki-system/scripts/hooks/session-memory start >/dev/null
[ "$(git status --porcelain .claude .agents)" = "$before" ] || fail "session start wrote into the project"
echo '{"session_id":"w"}' | $PY wiki-system/scripts/hooks/session-memory end >/dev/null

step "kit 0.9: one handoff block per terminal"
cp wiki/handoff.md "$TMP/handoff.keep"
printf '# Handoff\nOverwrite only your own block.\n\n## Claude Code (t5)\n- Updated: %s\n- Done: login page\n\n## Gemini (t6)\n- Updated: %s\n- Done: tests\n\n## Codex (old)\n- Updated: 2020-01-01\n- Done: long ago\n' "$(date +%F)" "$(date +%F)" > wiki/handoff.md
sleep 1
out="$(echo '{"session_id":"b6"}' | LLM_WIKI_TERMINAL=t6 $PY wiki-system/scripts/hooks/session-memory start)"
grep -q 'This terminal: t6' <<<"$out" || fail "start does not name this terminal: $out"
first="$(grep -m1 -n '^## Gemini (t6)' <<<"$out" | cut -d: -f1)"; other="$(grep -m1 -n '^## Claude Code (t5)' <<<"$out" | cut -d: -f1)"
[ -n "$first" ] && [ -n "$other" ] && [ "$first" -lt "$other" ] || fail "this terminal's block is not shown first"
grep -q 'Codex (old) - last updated 2020-01-01' <<<"$out" || fail "an old block is not shortened to one line"
echo '{"session_id":"b5"}' | LLM_WIKI_TERMINAL=t5 $PY wiki-system/scripts/hooks/session-memory start >/dev/null
sleep 1; mkdir -p src && echo b > src/blocks.py
sed -i.bak 's/- Done: tests/- Done: more tests/' wiki/handoff.md && rm -f wiki/handoff.md.bak   # t6 updates ITS block
echo '{"session_id":"b5"}' | LLM_WIKI_TERMINAL=t5 $PY wiki-system/scripts/hooks/session-memory note
grep -q 'src/blocks.py' .claude/state/handoff-missing-t5.txt || fail "another terminal's update hid t5's unrecorded work"
out="$(echo '{"session_id":"b7"}' | LLM_WIKI_TERMINAL=t6 $PY wiki-system/scripts/hooks/session-memory start)"
grep -q 'src/blocks.py' <<<"$out" && fail "t6 was shown t5's note"
out="$(echo '{"session_id":"b8"}' | LLM_WIKI_TERMINAL=t5 $PY wiki-system/scripts/hooks/session-memory start)"
grep -q 'src/blocks.py' <<<"$out" || fail "t5's next start does not show its noted work"
sed -i.bak 's/- Done: login page/- Done: login page and blocks/' wiki/handoff.md && rm -f wiki/handoff.md.bak
out="$(echo '{"session_id":"b9"}' | LLM_WIKI_TERMINAL=t5 $PY wiki-system/scripts/hooks/session-memory start)"
grep -q 'src/blocks.py' <<<"$out" && fail "t5's note stayed after t5 updated its own block"
for s in b5 b6 b7 b8 b9; do echo "{\"session_id\":\"$s\"}" | $PY wiki-system/scripts/hooks/session-memory end >/dev/null; done
rm -f src/blocks.py .claude/state/handoff-missing-t5.*; cp "$TMP/handoff.keep" wiki/handoff.md

step "kit 0.10: checkpoints, start text limit, time limit"
rm -f .claude/state/block-*; cp wiki/handoff.md "$TMP/handoff.keep10"; cp config.yaml "$TMP/config.keep10"; cp wiki/decisions.md "$TMP/decisions.keep10"
mkdir -p src
printf '{"type":"user","message":{"content":"fix the login, key %s%s"}}\n{"type":"assistant","message":{"content":[{"type":"text","text":"Fixing it."},{"type":"tool_use","name":"Edit","input":{"file_path":"%s/src/mine10.py"}}]}}\n' "sk-" "abcdefghijklmnopqrstuvwx" "$(native "$TMP/p")" > "$TMP/tr10.jsonl"
echo '{"session_id":"k10a"}' | LLM_WIKI_TERMINAL=t5 $PY wiki-system/scripts/hooks/session-memory start >/dev/null
echo '{"session_id":"k10b"}' | LLM_WIKI_TERMINAL=t6 $PY wiki-system/scripts/hooks/session-memory start >/dev/null
sleep 1; echo a > src/mine10.py; echo b > src/other10.py
printf '{"session_id":"k10a","transcript_path":"%s"}' "$(native "$TMP/tr10.jsonl")" | LLM_WIKI_TERMINAL=t5 $PY wiki-system/scripts/hooks/session-memory note
cp10="$(cat .claude/state/checkpoints/t5/*.md 2>/dev/null)"
grep -q 'fix the login' <<<"$cp10" || fail "no checkpoint with the owner's message"
grep -q 'sk-abcdef' <<<"$cp10" && fail "a key-like value reached the checkpoint"
grep -A1 "this terminal's AI edited" <<<"$cp10" | grep -q 'src/mine10.py' || fail "checkpoint does not list this terminal's own files"
grep -A2 'another terminal' <<<"$cp10" | grep -q 'src/other10.py' || fail "checkpoint does not mark the other files"
[ -z "$(git status --porcelain .claude/state)" ] || fail "checkpoints are not outside git"
out="$(echo '{"session_id":"k10c"}' | LLM_WIKI_TERMINAL=t5 $PY wiki-system/scripts/hooks/session-memory start)"
grep -q 'Last checkpoint' <<<"$out" || fail "an abruptly closed terminal does not get its checkpoint back"
out="$(echo '{"session_id":"k10d"}' | LLM_WIKI_TERMINAL=t6 $PY wiki-system/scripts/hooks/session-memory start)"
grep -q 'Last checkpoint' <<<"$out" && fail "another terminal was shown t5's checkpoint"
for i in $(seq 1 60); do printf '\n## D-%04d | Decision %s %s\n- Date: 2026-12-14 | Decided by: owner | Status: active\n- Decision: %s\n- Scope: whole project\n' "$((900+i))" "$i" "$(printf 'x%.0s' $(seq 1 60))" "$(printf 'y%.0s' $(seq 1 150))" >> wiki/decisions.md; done
sed -i.bak 's/start_max_chars: 9000/start_max_chars: 2500/' config.yaml && rm -f config.yaml.bak
out="$(echo '{"session_id":"k10e"}' | $PY wiki-system/scripts/hooks/session-memory start)"
[ "${#out}" -le 2600 ] || fail "start text is over its limit: ${#out} characters"
grep -q 'shortened: read wiki/decisions.md' <<<"$out" || fail "a shortened section does not say where to read on"
sed -i.bak 's/hook_time_limit_ms: 1000/hook_time_limit_ms: 1/' config.yaml && rm -f config.yaml.bak
out="$(echo '{"session_id":"k10f"}' | $PY wiki-system/scripts/hooks/session-memory start 2>/dev/null)"
grep -q 'took too long' <<<"$out" || fail "a slow start does not step aside"
grep -q 'TooSlow' .claude/state/hook-error.json || fail "a slow hook leaves no note for doctor"
for s in k10a k10b k10c k10d k10e k10f; do echo "{\"session_id\":\"$s\"}" | $PY wiki-system/scripts/hooks/session-memory end >/dev/null; done
cp "$TMP/decisions.keep10" wiki/decisions.md; cp "$TMP/config.keep10" config.yaml; cp "$TMP/handoff.keep10" wiki/handoff.md
rm -rf src/mine10.py src/other10.py .claude/state/checkpoints .claude/state/hook-error.json .claude/state/handoff-missing*

step "kit 0.8: commits of project files are never blocked by the memory guard"
printf '# Changelog\n## [2026-12-01] change | old note\n- [ ] T-001 old\n## D-0001 | old\n' > CHANGELOG.md
git add CHANGELOG.md && git -c user.email=t@t -c user.name=t commit -qm "project changelog"
printf '# Changelog\n' > CHANGELOG.md
git add CHANGELOG.md && git -c user.email=t@t -c user.name=t commit -qm "trim changelog" || fail "memory guard blocked a project file commit"
mkdir -p app && printf 'KEY=\n' > app/.env.example && git add app/.env.example
git -c user.email=t@t -c user.name=t commit -qm "example env in a sub-folder" || fail "secret check blocked a sub-folder .env.example"

step "path protection"
printf '{"tool_name":"Edit","tool_input":{"file_path":"%s/rules/security.md"}}' "$(native "$TMP/p")" | $PY wiki-system/scripts/hooks/protect-paths 2>/dev/null || fail "kit 0.8: the project's own rules/ blocked"
printf '{"tool_name":"Edit","tool_input":{"file_path":"%s/skills/own/README.md"}}' "$(native "$TMP/p")" | $PY wiki-system/scripts/hooks/protect-paths 2>/dev/null || fail "kit 0.8: the project's own skills/ blocked"
printf '{"tool_name":"Edit","tool_input":{"file_path":"%s/.env"}}' "$(native "$TMP/p")" | $PY wiki-system/scripts/hooks/protect-paths 2>/dev/null && fail ".env not protected" || true
grep -q 'protect-paths' .claude/settings.json || fail "protect-paths not on by default"
printf '{"tool_name":"Edit","tool_input":{"file_path":"%s/wiki-system/WIKI.md"}}' "$(native "$TMP/p")" | $PY wiki-system/scripts/hooks/protect-paths 2>/dev/null && fail "wiki-system/ not protected" || true
hook() { $PY wiki-system/scripts/hooks/protect-paths 2>/dev/null; }
printf '{"tool_name":"Edit","tool_input":{"file_path":"%s/wiki/decisions.md","old_string":"## D-0001 | X\\n- y","new_string":"- y"}}' "$(native "$TMP/p")" | hook && fail "edit removing a decision not blocked" || true
printf '{"tool_name":"Edit","tool_input":{"file_path":"%s/wiki/decisions.md","old_string":"## D-0001 | X\\n- Status: active","new_string":"## D-0001 | X\\n- Status: dropped"}}' "$(native "$TMP/p")" | hook || fail "status change blocked"
printf '{"tool_name":"Bash","tool_input":{"command":"git commit --no-verify -m x"}}' | hook && fail "--no-verify not blocked" || true
printf '{"tool_name":"Bash","tool_input":{"command":"WIKI_GUARD_OWNER_OK=1 git commit -m x"}}' | hook && fail "owner override not blocked for the agent" || true
printf '{"tool_name":"Bash","tool_input":{"command":"rm -f wiki/lessons.md"}}' | hook && fail "rm in wiki/ not blocked" || true
printf '{"tool_name":"Bash","tool_input":{"command":"ls wiki/ && git status"}}' | hook || fail "harmless command blocked"
printf '{"tool_name":"Bash","tool_input":{"command":"rm -rf ./raw/old.pdf"}}' | hook && fail "rm ./raw/ not blocked" || true
printf '{"tool_name":"Bash","tool_input":{"command":"cd /tmp && rm -rf ./raw/old.pdf"}}' | hook || fail "rm of another folder's raw/ blocked"
printf '{"tool_name":"Bash","tool_input":{"command":"grep -rn -- --no-verify docs/"}}' | hook || fail "a command mentioning --no-verify blocked"
[ -f .agents/hooks.json ] || fail "new project has no Gemini hooks (.agents/hooks.json)"
printf '{"tool_name":"Bash","tool_input":{"command":"git rm -q \\"wiki/topics/x.md\\""}}' | hook && fail "git rm in wiki/ not blocked" || true
printf '{"tool_name":"Bash","tool_input":{"command":"rm -rf src/assets/raw/old.png build/wiki/page.html node_modules/.cache/raw/x"}}' | hook || fail "rm of the project's own raw/ or wiki/ folders blocked"
printf '{"tool_name":"Bash","tool_input":{"command":"rm -rf dist && echo wiki/ raw/"}}' | hook || fail "rm next to a wiki/ mention blocked"

step "who wrote it (provenance)"
$PY wiki-system/scripts/task add "provenance task" --by "Codex (gpt-5)" >/dev/null
grep -q 'provenance task (added .* by Codex (gpt-5))' wiki/tasks.md || fail "task --by not recorded"
tid="$(grep -o 'T-[0-9]* provenance task' wiki/tasks.md | cut -d' ' -f1)"
$PY wiki-system/scripts/task done "$tid" --by "Claude Code (Opus 5.5)" >/dev/null
grep -q "(done .* by Claude Code (Opus 5.5))" wiki/tasks.md || fail "task done --by not recorded"
printf '\n## L-0005 | No author\n- Date: 2026-12-09 | Evidence: x | Tag: VERIFIED\n- Lesson: y\n- shareable: no\n' >> wiki/lessons.md
out="$($PY wiki-system/scripts/lint)"; grep -q "wiki/lessons.md: no 'By'" <<<"$out" || fail "lint: missing By not reported: $out"
sed -i.bak 's/^- Lesson: y$/- By: Gemini CLI (gemini-3), 2026-12-09\n- Lesson: y/' wiki/lessons.md && rm -f wiki/lessons.md.bak
out="$($PY wiki-system/scripts/lint)"; grep -q "no 'By'" <<<"$out" && fail "lint: By present but still reported: $out" || true
printf '# Change X\nStatus: proposed\n' > wiki/proposals/2026-12-10-change-x.md
out="$($PY wiki-system/scripts/lint)"; grep -q "wiki/proposals/: no 'By'" <<<"$out" || fail "lint: proposal without By not reported: $out"
rm wiki/proposals/2026-12-10-change-x.md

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
  out="$(cd "$TMP/linked" && $PY wiki-system/scripts/doctor || true)"; grep -qi 'inbox' <<<"$out" && fail "doctor still checks the inbox"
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
  
  grep -q '^## \[.*\] setup | Project created from starter kit$' "$TMP/v050/wiki/log.md" || fail "original log heading changed"
  ( cd "$TMP/v050" && git add -A &&
    git -c user.name=t -c user.email=t commit -qm upgrade ) || fail "upgrade commit blocked by the guard"
fi

V052=04b3167   # kit v0.5.2: the last layout with the kit's rules mixed into the project's files
if git -C "$KIT" cat-file -e "$V052^{commit}" 2>/dev/null; then
  step "upgrade-project from v0.5.2 moves the kit into wiki-system/, keeps the project's lines"
  git -C "$KIT" worktree add -q "$TMP/kit052" "$V052"
  bash "$TMP/kit052/scripts/new-project" --name v052 --dest "$TMP/v052" --git >/dev/null
  git -C "$KIT" worktree remove --force "$TMP/kit052"
  v() { git -C "$TMP/v052" -c user.name=t -c user.email=t "$@"; }
  v add -A && v commit -qm base
  echo "- Tabs, never spaces (project rule)." >> "$TMP/v052/AGENTS.md"; v commit -qam own
  $PY scripts/upgrade-project "$TMP/v052" --apply >/dev/null
  grep -q 'wiki-system/WIKI.md' "$TMP/v052/AGENTS.md" || fail "AGENTS.md not moved to the 0.6 layout"
  grep -q 'Tabs, never spaces (project rule)' "$TMP/v052/AGENTS.md" || fail "project line lost"
  [ ! -e "$TMP/v052/scripts/lint" ] && [ -f "$TMP/v052/wiki-system/scripts/lint" ] || fail "scripts not moved"
  grep -q 'wiki-system/scripts/py' "$TMP/v052/.claude/settings.json" || fail "Claude hooks not moved"
  cmp -s "$TMP/v052/.git/hooks/pre-commit" "$TMP/v052/wiki-system/scripts/hooks/pre-commit" || fail "pre-commit hook not moved"
  ( cd "$TMP/v052" && git add -A && git -c user.name=t -c user.email=t commit -qm upgrade ) || fail "0.6 upgrade commit blocked"
  out="$(cd "$TMP/v052" && $PY wiki-system/scripts/lint)"; grep -q ' 0 error(s)' <<<"$out" || fail "lint after 0.6 upgrade: $out"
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
  [ -f "$TMP/legacy/wiki-system/scripts/sync-skills" ] || fail "new script not added"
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
grep -q '| Code | .*`lib/`.*adopted' "$A/wiki/overview.md" || fail "adopt did not record the code folders in the overview"
grep -q '| Project adopted into starter kit | scripts/adopt-project' "$A/wiki/log.md" || fail "adopt not logged"
out="$($PY "$A/wiki-system/scripts/lint")"; grep -q ' 0 error(s)' <<<"$out" || fail "lint on adopted project: $out"
out="$($PY scripts/adopt-project "$A" 2>&1)" && fail "adopting twice allowed" || true
grep -q 'upgrade-project' <<<"$out" || fail "second adopt message: $out"
out="$($PY scripts/upgrade-project "$A")"; grep -q 'Already up to date' <<<"$out" || fail "upgrade of adopted project: $out"
grep -q 'README.md' <<<"$out" && fail "upgrade touches an adopted project's README" || true

step "adopt-project stops on reserved paths and writes nothing"
for taken in config.yaml CLAUDE.md raw/notes.txt rules/x.md .claude/settings.json wiki-system/WIKI.md; do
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
