#!/usr/bin/env bash
# Standalone test for kit 0.10: search ranking/stemming/sections, log size archiving,
# doctor hook-error/foreign-hooks/kit_parts, and agy-hook transcript_path passthrough.
# Run locally with: bash tests/kit010.sh
set -euo pipefail
KIT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
export LLM_WIKI_SETTINGS="$TMP/settings"
unset LLM_WIKI_TERMINAL
PY="bash $KIT/wiki-system/scripts/py"
step() { echo; echo "== $*"; }
native() { if command -v cygpath >/dev/null 2>&1; then cygpath -m "$1"; else echo "$1"; fi; }
fail() { echo "FAIL: $*" >&2; exit 1; }

TODAY="$($PY -c 'import datetime as dt; print(dt.date.today().isoformat())')"
YEAR="${TODAY%%-*}"

step "new-project"
bash "$KIT/scripts/new-project" --name kit010-test --type web-app --owner Tester --dest "$TMP/p" --git >/dev/null
cd "$TMP/p"
g() { git -c user.name=t -c user.email=t@t "$@"; }
g add -A && g commit -qm "base" || fail "initial commit failed"

step "search: ranks decision above log, stems monetize->monetization, shows section"
cat >> wiki/decisions.md <<EOF

## D-0001 | Subscription monetization
- Date: $TODAY | Decided by: owner | Status: active
- Scope: whole project
- By: Tester (none), $TODAY
- Decision: Plan monetization through monthly tiers.
- Owner's words: "monthly tiers"
EOF
cat >> wiki/log.md <<EOF

## [$TODAY] change | Discussed monetization | Tester (none)
- Reviewed monetization options and monetization rollout notes.

## [$TODAY] change | More monetization notes | Tester (none)
- Logged monetization questions and monetization benchmarks.
EOF
mkdir -p wiki/archive
cat > wiki/archive/log-2020.md <<EOF
# Log archive 2020

## [2020-01-01] change | Old monetization note | Tester (none)
- Old monetization discussion.
EOF

out_exact="$($PY wiki-system/scripts/search monetization)" || fail "search monetization exited non-zero"
dec_line="$(grep -n '^wiki/decisions.md' <<<"$out_exact" | head -n1 | cut -d: -f1)"
log_line="$(grep -n '^wiki/log.md' <<<"$out_exact" | head -n1 | cut -d: -f1)"
arc_line="$(grep -n '^wiki/archive/log-2020.md' <<<"$out_exact" | head -n1 | cut -d: -f1)"
[ -n "$dec_line" ] && [ -n "$log_line" ] && [ "$dec_line" -lt "$log_line" ] || fail "decision did not rank above log: $out_exact"
[ -n "$arc_line" ] && [ "$dec_line" -lt "$arc_line" ] || fail "decision did not rank above archive: $out_exact"
grep -q '## D-0001 | Subscription monetization' <<<"$out_exact" || fail "section heading missing in search output: $out_exact"

out_stem="$($PY wiki-system/scripts/search monetize)" || fail "search monetize exited non-zero"
dec_line2="$(grep -n '^wiki/decisions.md' <<<"$out_stem" | head -n1 | cut -d: -f1)"
log_line2="$(grep -n '^wiki/log.md' <<<"$out_stem" | head -n1 | cut -d: -f1)"
[ -n "$dec_line2" ] && [ -n "$log_line2" ] && [ "$dec_line2" -lt "$log_line2" ] || fail "stem search 'monetize' did not match monetization or rank decision above log: $out_stem"
grep -q '## D-0001 | Subscription monetization' <<<"$out_stem" || fail "section heading missing in stem search: $out_stem"
rm -f wiki/archive/log-2020.md

step "log size archive: log > 300 lines archived by cleanup --apply"
for i in $(seq 1 85); do
  printf '\n## [%s] change | Entry %03d | Tester (none)\n- Line a for %03d\n- Line b for %03d\n' "$TODAY" "$i" "$i" "$i" >> wiki/log.md
done
g add wiki/decisions.md wiki/log.md && g commit -qm "add decision and long log" || fail "commit of long log failed"
before_lines="$(wc -l < wiki/log.md)"
[ "$before_lines" -gt 300 ] || fail "expected log > 300 lines, got $before_lines"

rep="$(bash wiki-system/scripts/cleanup)"
grep -q 'oldest log entries to archive' <<<"$rep" || fail "cleanup report did not mention size archive: $rep"
[ ! -f "wiki/archive/log-$YEAR.md" ] || fail "cleanup report created archive file"

out="$(bash wiki-system/scripts/cleanup --apply)"
[ -f "wiki/archive/log-$YEAR.md" ] || fail "cleanup --apply did not create wiki/archive/log-$YEAR.md"
grep -q 'Entry 001' "wiki/archive/log-$YEAR.md" || fail "oldest entry not moved to archive"
grep -q 'Entry 085' wiki/log.md || fail "newest entry not kept in wiki/log.md"
! grep -q 'Entry 001' wiki/log.md || fail "archived entry still in wiki/log.md"

$PY -c '
import re, sys
from pathlib import Path
year = sys.argv[1]
log_text = Path("wiki/log.md").read_text(encoding="utf-8")
arc_text = Path(f"wiki/archive/log-{year}.md").read_text(encoding="utf-8")
# Exclude the Monthly cleanup entry added by cleanup --apply itself
parts = re.split(r"(?m)^(?=## \[)", log_text)[1:]
non_cleanup = [e for e in parts if "Monthly cleanup" not in e]
entry_lines = sum(len(e.splitlines()) for e in non_cleanup)
assert entry_lines <= 150, f"expected <= 150 entry lines kept, got {entry_lines}"
combined = log_text + "\n" + arc_text
for i in range(1, 86):
    assert f"Entry {i:03d}" in combined, f"Entry {i:03d} lost during archive"
' "$YEAR" || fail "log archive line count or preservation check failed"

g add -A && g commit -qm "archive long log" || fail "pre-commit guard blocked archiving long log"

step "doctor: reports hook-error.json, foreign hooks (untouched), and kit_parts"
mkdir -p .claude/state
cat > .claude/state/hook-error.json <<EOF
{"time":"${TODAY}T12:00:00","hook":"session-memory start","error":"TimeoutExpired"}
EOF
$PY -c '
import json
from pathlib import Path
p = Path(".claude/settings.json")
d = json.loads(p.read_text(encoding="utf-8"))
d["hooks"]["PostToolUse"] = [{"hooks": [{"type": "command", "command": "echo project-hook"}]}]
p.write_text(json.dumps(d, indent=2) + "\n", encoding="utf-8")
p2 = Path(".agents/hooks.json")
d2 = json.loads(p2.read_text(encoding="utf-8"))
d2["project-own"] = {"SessionStart": [{"type": "command", "command": "echo project-agy"}]}
p2.write_text(json.dumps(d2, indent=2) + "\n", encoding="utf-8")
'
printf '\nkit_parts:\n  claude_hooks: on\n  agy_hooks: on\n' >> config.yaml
claude_before="$(cat .claude/settings.json)"
agents_before="$(cat .agents/hooks.json)"

doc_out="$($PY wiki-system/scripts/doctor || true)"
grep -q '\[WARN\].*hook-error\.json' <<<"$doc_out" || fail "doctor did not warn about hook-error.json: $doc_out"
grep -q "${TODAY}T12:00:00" <<<"$doc_out" && grep -q 'TimeoutExpired' <<<"$doc_out" || fail "doctor hook-error line missing time or error type: $doc_out"
grep -q '\[INFO\].*foreign hook entries in \.claude/settings\.json' <<<"$doc_out" || fail "doctor did not report foreign Claude hooks: $doc_out"
grep -q '\[INFO\].*foreign hook entries in \.agents/hooks\.json' <<<"$doc_out" || fail "doctor did not report foreign agy hooks: $doc_out"
grep -q '\[INFO\].*kit_parts:.*claude_hooks=on' <<<"$doc_out" || fail "doctor did not report kit_parts: $doc_out"
[ "$(cat .claude/settings.json)" = "$claude_before" ] || fail "doctor modified .claude/settings.json"
[ "$(cat .agents/hooks.json)" = "$agents_before" ] || fail "doctor modified .agents/hooks.json"
rm -f .claude/state/hook-error.json

step "agy-hook: stop passes transcript_path, exits 0 and prints {}"
PDIR="$(native "$TMP/p")"
TRANSCRIPT="$TMP/fake-transcript.jsonl"
cat > "$TRANSCRIPT" <<'EOF'
{"type":"user","message":{"role":"user","content":"check kit 0.10"}}
{"type":"assistant","message":{"role":"assistant","content":"working on it"}}
EOF
TDIR="$(native "$TRANSCRIPT")"

agy_stop_cmd="$($PY -c '
import json
h = json.load(open(".agents/hooks.json", encoding="utf-8"))["llm-wiki"]
print(h["Stop"][0]["command"])
')"
stop_out="$(printf '{"conversationId":"conv-010","cwd":"%s","hookEventName":"Stop","transcriptPath":"%s","lastUserInput":"check kit 0.10","continuationActive":false}' "$PDIR" "$TDIR" | ( cd "$TMP/p/.agents" && sh -c "$agy_stop_cmd" ))" || fail "agy-hook stop exited non-zero"
[ "$stop_out" = "{}" ] || fail "agy-hook stop did not print {}: $stop_out"

# Verify exact payload forwarded by agy-hook start and stop using an isolated spy
mkdir -p "$TMP/spy/wiki-system/scripts/hooks" "$TMP/spy/wiki"
cp wiki-system/scripts/hooks/agy-hook "$TMP/spy/wiki-system/scripts/hooks/agy-hook"
cat > "$TMP/spy/wiki-system/scripts/hooks/session-memory" <<'EOF'
#!/usr/bin/env python3
import json, sys
from pathlib import Path
mode = sys.argv[1] if len(sys.argv) > 1 else ""
Path(f"spy-{mode}.json").write_text(sys.stdin.read(), encoding="utf-8")
if mode == "start":
    print("ok-start")
EOF
chmod +x "$TMP/spy/wiki-system/scripts/hooks/session-memory"
SPY_DIR="$(native "$TMP/spy")"
printf '{"conversationId":"c1","cwd":"%s","transcriptPath":"%s","lastUserInput":"hello start"}' "$SPY_DIR" "$TDIR" \
  | $PY "$TMP/spy/wiki-system/scripts/hooks/agy-hook" start >/dev/null
printf '{"conversationId":"c1","cwd":"%s","transcriptPath":"%s","lastUserInput":"hello stop","continuationActive":false}' "$SPY_DIR" "$TDIR" \
  | $PY "$TMP/spy/wiki-system/scripts/hooks/agy-hook" stop > "$TMP/spy/stop.out"
[ "$(cat "$TMP/spy/stop.out")" = "{}" ] || fail "spy agy-hook stop did not print {}"
$PY -c '
import json, sys
from pathlib import Path
spy_dir, want_tp = Path(sys.argv[1]), sys.argv[2]
for mode, want_input in (("start", "hello start"), ("note", "hello stop")):
    d = json.loads((spy_dir / f"spy-{mode}.json").read_text(encoding="utf-8"))
    assert d.get("transcript_path") == want_tp, f"{mode}: bad transcript_path: {d}"
    assert d.get("harness") == "agy", f"{mode}: bad harness: {d}"
    assert d.get("last_user_input") == want_input, f"{mode}: bad last_user_input: {d}"
' "$TMP/spy" "$TDIR" || fail "agy-hook did not forward transcript_path/harness/last_user_input"

[ ! -e wiki-system/scripts/__pycache__ ] && [ ! -e wiki-system/scripts/hooks/__pycache__ ] || fail "__pycache__ created in project"

step "upgrade-project: adds missing session config defaults without touching custom values"
UP="$TMP/up"
bash "$KIT/scripts/new-project" --name up-test --type web-app --owner Tester --dest "$UP" --git >/dev/null
$PY -c '
import re, sys
from pathlib import Path
p = Path(sys.argv[1]) / "config.yaml"
t = p.read_text(encoding="utf-8")
t = re.sub(r"(?ms)^session:\s*\n(?:[ \t]+.*\n?)*", "session: # project session settings\n  handoff_reminder_minutes: 45\n\n  stop_hook: remind\n\n", t)
t = re.sub(r"kit_version:\s*\"[^\"]+\"", "kit_version: \"0.8.0\"", t, count=1)
p.write_text(t, encoding="utf-8")
' "$UP"
up_out="$($PY "$KIT/scripts/upgrade-project" "$UP" --apply)" || fail "upgrade-project failed: $up_out"
[ "$(grep -c '^session:' "$UP/config.yaml")" -eq 1 ] || fail "duplicate session: section created"
[ "$(grep -c 'stop_hook:' "$UP/config.yaml")" -eq 1 ] || fail "duplicate stop_hook created across blank line"
grep -q 'handoff_reminder_minutes: 45' "$UP/config.yaml" || fail "custom session value was overwritten"
grep -q 'stop_hook: remind' "$UP/config.yaml" || fail "custom stop_hook after blank line was overwritten"
grep -q 'start_max_chars: 9000' "$UP/config.yaml" || fail "missing start_max_chars not added on upgrade"
grep -q 'checkpoint_minutes: 10' "$UP/config.yaml" || fail "missing checkpoint_minutes not added on upgrade"
grep -q 'auto_commit_memory: false' "$UP/config.yaml" || fail "missing auto_commit_memory not added on upgrade"

step "session-memory: named terminal without prior start falls back to handoff mtime"
FB="$TMP/fb"
bash "$KIT/scripts/new-project" --name fb-test --type web-app --owner Tester --dest "$FB" --git >/dev/null
cd "$FB"
g add -A && g commit -qm "base"
sed -i.bak 's/stop_hook: quiet/stop_hook: remind/' config.yaml && rm -f config.yaml.bak
mkdir -p src && echo "old" > src/older-untracked.py
touch wiki/handoff.md; sleep 1
echo "x" > src/only-new.py
FBDIR="$(native "$FB")"
out_fb="$(echo '{"session_id":"never-started"}' | LLM_WIKI_TERMINAL=t99 CLAUDE_PROJECT_DIR="$FBDIR" $PY wiki-system/scripts/hooks/session-memory stop)"
grep -q 'src/only-new.py' <<<"$out_fb" || fail "fallback stop missed src/only-new.py: $out_fb"
! grep -q 'src/older-untracked.py' <<<"$out_fb" || fail "fallback stop listed older files: $out_fb"

echo; echo "ALL KIT 0.10 TESTS PASSED"
