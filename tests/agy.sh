#!/usr/bin/env bash
# Standalone test for Antigravity CLI hooks (.agents/hooks.json, agy-hook) and
# memory-only protect-paths.
# Run locally with: bash tests/agy.sh
set -euo pipefail
KIT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
export LLM_WIKI_SETTINGS="$TMP/settings"
unset LLM_WIKI_TERMINAL
PY="bash $KIT/wiki-system/scripts/py"
step() { echo; echo "== $*"; }
native() { if command -v cygpath >/dev/null 2>&1; then cygpath -m "$1"; else echo "$1"; fi; }
fail() { echo "FAIL: $*" >&2; exit 1; }

step "new-project copies .agents/hooks.json and agy-hook"
bash "$KIT/scripts/new-project" --name agy-test --type web-app --owner Tester --dest "$TMP/p" --git >/dev/null
cd "$TMP/p"
[ -f .agents/hooks.json ] || fail ".agents/hooks.json not copied by new-project"
[ -f wiki-system/scripts/hooks/agy-hook ] || fail "agy-hook not copied by new-project"

step ".agents/hooks.json schema check"
$PY -c '
import json, sys
data = json.load(open(".agents/hooks.json", encoding="utf-8"))
assert "llm-wiki" in data, f"missing llm-wiki hook: {data}"
hook = data["llm-wiki"]
for ev, mode in [("SessionStart", "start"), ("Stop", "stop")]:
    arr = hook.get(ev)
    assert isinstance(arr, list) and arr, f"{ev} must be a non-empty flat list"
    assert isinstance(arr[0], dict) and "command" in arr[0], f"{ev} must be flat handler objects"
    assert "hooks" not in arr[0], f"{ev} must be flat, not grouped"
    assert f"../wiki-system/scripts/py ../wiki-system/scripts/hooks/agy-hook {mode}" in arr[0]["command"]
pre = hook.get("PreToolUse")
assert isinstance(pre, list) and pre, "PreToolUse must be a non-empty grouped list"
assert pre[0].get("matcher") == "write_file|edit_file|run_command", f"bad matcher: {pre[0]}"
handlers = pre[0].get("hooks")
assert isinstance(handlers, list) and handlers and "command" in handlers[0]
assert "../wiki-system/scripts/py ../wiki-system/scripts/hooks/agy-hook pretool" in handlers[0]["command"]
' || fail ".agents/hooks.json schema mismatch"

PDIR="$(native "$TMP/p")"
run_agy() {
  local mode="$1"
  local cmd
  cmd="$($PY -c '
import json, sys
h = json.load(open(".agents/hooks.json", encoding="utf-8"))["llm-wiki"]
m = sys.argv[1]
if m == "start": print(h["SessionStart"][0]["command"])
elif m == "stop": print(h["Stop"][0]["command"])
else: print(h["PreToolUse"][0]["hooks"][0]["command"])
' "$mode")"
  ( cd "$TMP/p/.agents" && sh -c "$cmd" )
}

step "agy-hook start (SessionStart)"
out="$(printf '{"conversationId":"conv-123","workspacePaths":["%s"],"cwd":"%s","hookEventName":"SessionStart"}' "$PDIR" "$PDIR" | run_agy start)"
$PY -c '
import json, sys
d = json.loads(sys.argv[1])
assert set(d.keys()) == {"injectSteps"}, f"unexpected keys: {d}"
steps = d["injectSteps"]
assert isinstance(steps, list) and len(steps) == 1
msg = steps[0]["systemMessage"]["systemMessage"]
assert "# Project memory: agy-test" in msg, f"missing memory header: {msg[:200]}"
' "$out" || fail "agy-hook start output invalid: $out"
[ -f .claude/state/last-start ] || fail "agy-hook start did not run session-memory start"

step "agy-hook stop (Stop)"
out="$(printf '{"conversationId":"conv-123","cwd":"%s","hookEventName":"Stop","terminationReason":"NO_TOOL_CALL","continuationActive":false,"fullyIdle":true}' "$PDIR" | run_agy stop)"
$PY -c '
import json, sys
d = json.loads(sys.argv[1])
assert isinstance(d, dict), f"stop output not a JSON object: {d}"
assert d.get("decision") != "continue", f"stop hook must never force a turn: {d}"
' "$out" || fail "agy-hook stop output invalid: $out"

if $PY -c '
import pathlib, re
src = pathlib.Path("wiki-system/scripts/hooks/session-memory").read_text(encoding="utf-8")
raise SystemExit(0 if re.search(r"\bdef note\b", src) else 1)
'; then
  touch wiki/handoff.md; sleep 1
  printf '{"conversationId":"conv-note","workspacePaths":["%s"],"cwd":"%s","hookEventName":"SessionStart"}' "$PDIR" "$PDIR" | run_agy start >/dev/null
  mkdir -p src && echo "work" > src/unrecorded.py
  out="$(printf '{"conversationId":"conv-note","cwd":"%s","hookEventName":"Stop","terminationReason":"NO_TOOL_CALL","continuationActive":false,"fullyIdle":true}' "$PDIR" | run_agy stop)"
  $PY -c 'import json, sys; d = json.loads(sys.argv[1]); assert d.get("decision") != "continue"' "$out" || fail "agy-hook stop continued turn"
  [ -f .claude/state/handoff-missing.txt ] && grep -q 'src/unrecorded.py' .claude/state/handoff-missing.txt || fail "session-memory note did not record unrecorded work"
  rm -f src/unrecorded.py .claude/state/handoff-missing.txt
else
  echo "(session-memory 'note' mode not present yet; skipping note-recording check)"
fi

step "agy-hook pretool (PreToolUse)"
mkdir -p raw src
echo "existing source" > raw/existing.txt
printf '\n## D-0001 | Keep me\n- Date: 2026-12-14 | Decided by: owner | Status: active\n\n## D-0002 | Also keep\n- Date: 2026-12-14 | Decided by: owner | Status: active\n' >> wiki/decisions.md

expect_pretool() {
  local want="$1" label="$2" payload="$3"
  local out
  out="$(printf '%s' "$payload" | run_agy pretool)" || fail "$label: non-zero exit"
  $PY -c '
import json, sys
want, label, raw = sys.argv[1], sys.argv[2], sys.argv[3]
d = json.loads(raw)
assert set(d.keys()) <= {"decision", "reason"}, f"{label}: unexpected keys {d}"
assert d.get("decision") == want, f"{label}: expected {want}, got {d}"
if want == "deny":
    assert d.get("reason"), f"{label}: deny without reason: {d}"
' "$want" "$label" "$out" || fail "$label"
}

mk_call() {
  $PY -c '
import json, sys
cwd, name, args_json = sys.argv[1], sys.argv[2], sys.argv[3]
print(json.dumps({
    "conversationId": "conv-123",
    "cwd": cwd,
    "workspacePaths": [cwd],
    "hookEventName": "PreToolUse",
    "toolCall": {"id": "t1", "name": name, "args": json.loads(args_json)},
}))
' "$PDIR" "$1" "$2"
}

expect_pretool allow "rules/ edit allowed" "$(mk_call edit_file "{\"Path\":\"$PDIR/rules/security.md\",\"Target\":\"a\",\"Replacement\":\"b\"}")"
expect_pretool allow "skills/ edit allowed" "$(mk_call edit_file "{\"Path\":\"$PDIR/skills/ingest-source/SKILL.md\",\"Target\":\"a\",\"Replacement\":\"b\"}")"
expect_pretool allow "CHANGELOG write allowed" "$(mk_call write_file "{\"Path\":\"$PDIR/CHANGELOG.md\",\"Content\":\"# Changelog\"}")"
expect_pretool deny  "wiki-system/ edit denied" "$(mk_call edit_file "{\"Path\":\"$PDIR/wiki-system/WIKI.md\",\"Target\":\"a\",\"Replacement\":\"b\"}")"
expect_pretool allow "new raw/ file allowed" "$(mk_call write_file "{\"Path\":\"$PDIR/raw/new-source.txt\",\"Content\":\"notes\"}")"
expect_pretool deny  "existing raw/ file denied" "$(mk_call write_file "{\"Path\":\"$PDIR/raw/existing.txt\",\"Content\":\"changed\"}")"
expect_pretool deny  "wiki entry removal denied" "$(mk_call edit_file "{\"Path\":\"$PDIR/wiki/decisions.md\",\"Target\":\"## D-0001 | Keep me\\n- Status: active\",\"Replacement\":\"- Status: active\"}")"
expect_pretool deny  "wiki multi-Edits removal denied" "$(mk_call edit_file "{\"Path\":\"$PDIR/wiki/decisions.md\",\"Edits\":[{\"Target\":\"active\",\"Replacement\":\"active\"},{\"Target\":\"## D-0002 | Also keep\",\"Replacement\":\"removed\"}]}")"
expect_pretool allow "wiki status update allowed" "$(mk_call edit_file "{\"Path\":\"$PDIR/wiki/decisions.md\",\"Target\":\"## D-0001 | Keep me\\n- Status: active\",\"Replacement\":\"## D-0001 | Keep me\\n- Status: dropped\"}")"
expect_pretool allow "wiki write_file Append allowed" "$(mk_call write_file "{\"Path\":\"$PDIR/wiki/decisions.md\",\"Content\":\"\\n## D-0003 | Added\\n\",\"Append\":true}")"
expect_pretool deny  ".env denied" "$(mk_call write_file "{\"Path\":\"$PDIR/.env\",\"Content\":\"SECRET=1\"}")"
expect_pretool deny  "nested .env.local denied" "$(mk_call edit_file "{\"Path\":\"$PDIR/apps/web/.env.local\",\"Target\":\"a\",\"Replacement\":\"b\"}")"
expect_pretool allow ".env.example allowed" "$(mk_call write_file "{\"Path\":\"$PDIR/.env.example\",\"Content\":\"KEY=\"}")"
expect_pretool allow "nested .env.example allowed" "$(mk_call write_file "{\"Path\":\"$PDIR/apps/web/.env.example\",\"Content\":\"KEY=\"}")"
expect_pretool allow "nested prod.env.example allowed" "$(mk_call write_file "{\"Path\":\"$PDIR/apps/web/prod.env.example\",\"Content\":\"KEY=\"}")"
expect_pretool allow "grep --no-verify allowed" "$(mk_call run_command '{"CommandLine":"grep --no-verify README.md"}')"
expect_pretool allow "echo WIKI_GUARD_OWNER_OK allowed" "$(mk_call run_command '{"CommandLine":"echo WIKI_GUARD_OWNER_OK=1"}')"
expect_pretool allow "git commit message mentioning flags allowed" "$(mk_call run_command '{"CommandLine":"git commit -m \"avoid --no-verify and WIKI_GUARD_OWNER_OK\""}')"
expect_pretool deny  "git commit --no-verify denied" "$(mk_call run_command '{"CommandLine":"git commit --no-verify -m x"}')"
expect_pretool deny  "git commit -n denied" "$(mk_call run_command '{"CommandLine":"git commit -n -m x"}')"
expect_pretool deny  "setting WIKI_GUARD_OWNER_OK denied" "$(mk_call run_command '{"CommandLine":"WIKI_GUARD_OWNER_OK=1 git commit -m x"}')"
expect_pretool deny  "export WIKI_GUARD_OWNER_OK denied" "$(mk_call run_command '{"CommandLine":"export WIKI_GUARD_OWNER_OK=1 && git commit -m x"}')"
expect_pretool allow "cd src && rm raw/x allowed" "$(mk_call run_command '{"CommandLine":"cd src && rm raw/x"}')"
expect_pretool deny  "cd src && rm ../raw/x denied" "$(mk_call run_command '{"CommandLine":"cd src && rm ../raw/x"}')"
expect_pretool deny  "subshell cd does not hide root rm" "$(mk_call run_command '{"CommandLine":"(cd src && rm raw/x) && rm raw/y"}')"
expect_pretool deny  "rm wiki/lessons.md denied" "$(mk_call run_command '{"CommandLine":"rm -f wiki/lessons.md"}')"
expect_pretool deny  "git rm wiki/log.md denied" "$(mk_call run_command '{"CommandLine":"git rm wiki/log.md"}')"
expect_pretool allow "unknown tool allowed" "$(mk_call read_file "{\"Path\":\"$PDIR/.env\"}")"
expect_pretool allow "malformed stdin fails open" "not-json{{"

step "protect-paths direct Claude Code JSON interface"
export CLAUDE_PROJECT_DIR="$PDIR"
pblock() {
  local rc=0 err
  err="$($PY wiki-system/scripts/hooks/protect-paths 2>&1 >/dev/null)" || rc=$?
  [ "$rc" -eq 2 ] && [ -n "$err" ] || fail "expected exit 2 + stderr, got rc=$rc err=$err"
}
pallow() {
  $PY wiki-system/scripts/hooks/protect-paths 2>/dev/null || fail "expected exit 0 (allow)"
}
printf '{"tool_name":"Edit","tool_input":{"file_path":"%s/rules/security.md"}}' "$PDIR" | pallow
printf '{"tool_name":"Edit","tool_input":{"file_path":"%s/skills/ingest-source/SKILL.md"}}' "$PDIR" | pallow
printf '{"tool_name":"Write","tool_input":{"file_path":"%s/CHANGELOG.md","content":"x"}}' "$PDIR" | pallow
printf '{"tool_name":"Edit","tool_input":{"file_path":"%s/wiki/decisions.md","old_string":"## D-0001 | X","new_string":"X"}}' "$PDIR" | pblock
printf '{"tool_name":"Write","tool_input":{"file_path":"%s/.env","content":"K=1"}}' "$PDIR" | pblock
printf '{"tool_name":"Write","tool_input":{"file_path":"%s/apps/web/.env.example","content":"K="}}' "$PDIR" | pallow
printf '{"tool_name":"Bash","tool_input":{"command":"grep --no-verify README.md"}}' | pallow
printf '{"tool_name":"Bash","tool_input":{"command":"git commit --no-verify -m x"}}' | pblock
printf '{"tool_name":"Bash","tool_input":{"command":"cd src && rm raw/x"}}' | pallow

echo; echo "ALL AGY TESTS PASSED"
