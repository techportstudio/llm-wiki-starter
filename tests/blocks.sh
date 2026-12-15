#!/usr/bin/env bash
# Standalone test for kit 0.9 per-terminal handoff blocks:
# handoff_blocks.py unit checks, agy-hook LLM_WIKI_TERMINAL passthrough,
# lint per-block limits & stale NOTE, cleanup report & --apply archive + pre-commit guard.
# Run locally with: bash tests/blocks.sh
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
OLD_DATE="$($PY -c 'import datetime as dt; print((dt.date.today() - dt.timedelta(days=20)).isoformat())')"
OLDER_DATE="$($PY -c 'import datetime as dt; print((dt.date.today() - dt.timedelta(days=30)).isoformat())')"

step "new-project copies handoff_blocks.py"
bash "$KIT/scripts/new-project" --name blocks-test --type web-app --owner Tester --dest "$TMP/p" --git >/dev/null
cd "$TMP/p"
[ -f wiki-system/scripts/handoff_blocks.py ] || fail "handoff_blocks.py not copied by new-project"
g() { git -c user.name=t -c user.email=t@t "$@"; }
g add -A && g commit -qm "base" || fail "initial commit failed"

step "handoff_blocks unit checks"
$PY -c '
import datetime as dt
import sys
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path("wiki-system/scripts").resolve()))
import handoff_blocks as hb

# terminal_name sanitising
assert hb.terminal_name({}) == ""
assert hb.terminal_name({"LLM_WIKI_TERMINAL": "t5"}) == "t5"
assert hb.terminal_name({"LLM_WIKI_TERMINAL": " t5 (bad)/!@#\n "}) == "t5 bad"
assert len(hb.terminal_name({"LLM_WIKI_TERMINAL": "a" * 60})) == 40

# parse without blocks
plain = "# Handoff\n\n- Done: plain work\n"
pre, bs = hb.parse(plain)
assert pre == plain and bs == [], f"unexpected plain parse: {(pre, bs)}"

# parse with preamble and blocks
today = dt.date(2026, 12, 14)
sample = (
    "---\ntitle: Handoff\nupdated: 2026-12-14\n---\n"
    "# Handoff\n\nIntro line.\n\n"
    "## Claude Code (t1)\n"
    "- Updated: 2026-12-01\n"
    "- Done: old task\n\n"
    "## Gemini (t2)\n"
    "- Updated: 2026-12-14\n"
    "- Done: current task\n\n"
    "## Codex (t3)\n"
    "- Done: undated task\n"
)
pre, bs = hb.parse(sample)
assert pre.endswith("Intro line."), f"bad preamble: {pre!r}"
assert len(bs) == 3
assert (bs[0].tool, bs[0].terminal, bs[0].updated) == ("Claude Code", "t1", dt.date(2026, 12, 1))
assert bs[0].stale(7, today) is True
assert bs[0].stale(0, today) is False
assert bs[1].stale(7, today) is False
assert bs[2].updated is None and bs[2].stale(7, today) is False
assert bs[1].lines() == 3

# own (case-insensitive)
assert hb.own(bs, "T2") is bs[1]
assert hb.own(bs, "t9") is None
assert hb.own(bs, "") is None

# too_long: without blocks vs per-block
long_plain = "\n".join(f"- line {i}" for i in range(45))
assert len(hb.too_long(long_plain, 40, 5000)) == 1
assert hb.too_long(long_plain, 40, 5000)[0].startswith("wiki/handoff.md:")
two_small = (
    "# Handoff\n\n## Tool A (t1)\n" + "\n".join(f"- a {i}" for i in range(25)) +
    "\n\n## Tool B (t2)\n" + "\n".join(f"- b {i}" for i in range(25))
)
assert hb.too_long(two_small, 40, 5000) == []
one_big = (
    "# Handoff\n\n## Tool A (t1)\n" + "\n".join(f"- a {i}" for i in range(10)) +
    "\n\n## Tool B (t2)\n" + "\n".join(f"- b {i}" for i in range(42))
)
msgs = hb.too_long(one_big, 40, 5000)
assert len(msgs) == 1 and msgs[0].startswith("Tool B (t2):"), f"bad too_long: {msgs}"

# for_start with LLM_WIKI_TERMINAL
assert hb.for_start(plain, "", 7, today) == plain          # a normal terminal: unchanged
named = hb.for_start(plain, "t2", 7, today)                  # a named terminal is told to start its block
assert named.startswith("(This terminal: t2.") and named.endswith(plain)
t2 = hb.terminal_name({"LLM_WIKI_TERMINAL": "t2"})
shown = hb.for_start(sample, t2, 7, today)
assert "(This terminal: t2." in shown
assert shown.index("## Gemini (t2)") < shown.index("## Claude Code (t1)")
assert "older than 7 days (not shown)" in shown
assert "- Done: old task" not in shown
# own stale block stays shown in full
shown_t1 = hb.for_start(sample, "t1", 7, today)
assert "- Done: old task" in shown_t1
# unknown terminal gets add hint
shown_t9 = hb.for_start(sample, "t9", 7, today)
assert "This terminal: t9" in shown_t9 and "it has none yet, add it." in shown_t9
' || fail "handoff_blocks unit checks failed"

step "agy-hook start passes LLM_WIKI_TERMINAL to session-memory"
PDIR="$(native "$TMP/p")"
cat > wiki/handoff.md <<EOF
---
title: Handoff
updated: $TODAY
---
# Handoff

## Claude Code (t1)
- Updated: $TODAY
- Done: block one
EOF
agy_cmd="$($PY -c '
import json
h = json.load(open(".agents/hooks.json", encoding="utf-8"))["llm-wiki"]
print(h["SessionStart"][0]["command"])
')"
out="$(printf '{"conversationId":"conv-t9","workspacePaths":["%s"],"cwd":"%s","hookEventName":"SessionStart"}' "$PDIR" "$PDIR" | ( cd "$TMP/p/.agents" && LLM_WIKI_TERMINAL=t9 sh -c "$agy_cmd" ))"
msg="$($PY -c '
import json, sys
d = json.loads(sys.argv[1])
msg = d["injectSteps"][0]["systemMessage"]["systemMessage"]
assert "# Project memory: blocks-test" in msg, f"missing header: {msg[:200]}"
print(msg)
' "$out")" || fail "agy-hook start output invalid: $out"
grep -q 'This terminal: t9' <<<"$msg" || fail "agy-hook start did not pass LLM_WIKI_TERMINAL=t9 through to session-memory: $msg"
echo "PASS: agy-hook start passed LLM_WIKI_TERMINAL=t9 through to session-memory"

step "lint per-block limits"
# 1) Two small blocks (combined > 40 lines, each <= 40 lines) -> 0 warnings
{
  printf -- '---\ntitle: Handoff\nupdated: %s\n---\n# Handoff\n\nOne block per terminal.\n\n## Claude Code (t1)\n- Updated: %s\n' "$TODAY" "$TODAY"
  for i in $(seq 1 24); do echo "- a line $i"; done
  printf '\n## Gemini (t2)\n- Updated: %s\n' "$TODAY"
  for i in $(seq 1 24); do echo "- b line $i"; done
} > wiki/handoff.md
out="$($PY wiki-system/scripts/lint)"
grep -q ' 0 error(s), 0 warning(s)' <<<"$out" || fail "lint flagged 2 small blocks: $out"

# 2) One block over 40 lines warns naming only that block
{
  printf -- '---\ntitle: Handoff\nupdated: %s\n---\n# Handoff\n\n## Claude Code (t1)\n- Updated: %s\n- Done: short\n\n## Codex (t2)\n- Updated: %s\n' "$TODAY" "$TODAY" "$TODAY"
  for i in $(seq 1 42); do echo "- long line $i"; done
} > wiki/handoff.md
out="$($PY wiki-system/scripts/lint)"
grep -q ' 0 error(s), 1 warning(s)' <<<"$out" || fail "expected 1 warning for 1 over-limit block: $out"
grep -q 'Codex (t2)' <<<"$out" || fail "warning did not name over-limit block Codex (t2): $out"
! grep -q 'Claude Code (t1)' <<<"$out" || fail "warning named short block Claude Code (t1): $out"

# 3) No blocks behaves as before
{
  printf -- '---\ntitle: Handoff\nupdated: %s\n---\n# Handoff\n' "$TODAY"
  for i in $(seq 1 45); do echo "- plain line $i"; done
} > wiki/handoff.md
out="$($PY wiki-system/scripts/lint)"
grep -q 'wiki/handoff.md: .*Rewrite it' <<<"$out" || fail "lint without blocks did not warn as before: $out"

step "lint stale NOTE and handoff_stale_days: 0"
cat > wiki/handoff.md <<EOF
---
title: Handoff
updated: $TODAY
---
# Handoff

Keep one block per terminal.

## Claude Code (t1)
- Updated: $OLD_DATE
- Done: old work from terminal 1

## Gemini (t2)
- Updated: $TODAY
- Done: active work from terminal 2
- Pending: finish review
EOF
out="$($PY wiki-system/scripts/lint)"
grep -q ' 0 error(s), 0 warning(s)' <<<"$out" || fail "stale block counted as warning/error: $out"
grep -q "NOTE  wiki/handoff.md: block .*Claude Code (t1).* last updated $OLD_DATE; cleanup --apply moves it to wiki/archive/handoff-blocks.md" <<<"$out" || fail "stale NOTE missing or malformed: $out"
! grep -q 'NOTE.*Gemini (t2)' <<<"$out" || fail "fresh block flagged in NOTE: $out"

cp config.yaml "$TMP/config.bak"
$PY -c 'import re; from pathlib import Path; p = Path("config.yaml"); p.write_text(re.sub(r"(handoff_stale_days:\s*)\d+", r"\g<1>0", p.read_text(encoding="utf-8")), encoding="utf-8")'
out="$($PY wiki-system/scripts/lint)"
! grep -q 'cleanup --apply moves it to wiki/archive/handoff-blocks.md' <<<"$out" || fail "handoff_stale_days: 0 did not disable stale NOTE: $out"
mv "$TMP/config.bak" config.yaml

step "cleanup report, --apply archive, and pre-commit guard"
g add wiki/handoff.md && g commit -qm "add two handoff blocks" || fail "commit of two handoff blocks failed"
before_handoff="$(cat wiki/handoff.md)"

out="$(bash wiki-system/scripts/cleanup)"
grep -q 'Claude Code (t1)' <<<"$out" && grep -q "$OLD_DATE" <<<"$out" || fail "cleanup report did not list stale block: $out"
[ ! -e wiki/archive/handoff-blocks.md ] || fail "cleanup report created archive file"
[ "$(cat wiki/handoff.md)" = "$before_handoff" ] || fail "cleanup report modified wiki/handoff.md"

out="$(bash wiki-system/scripts/cleanup --apply)"
[ -f wiki/archive/handoff-blocks.md ] || fail "cleanup --apply did not create wiki/archive/handoff-blocks.md"
grep -q '^# ' wiki/archive/handoff-blocks.md || fail "archive file missing title"
grep -q '^## Claude Code (t1)$' wiki/archive/handoff-blocks.md || fail "archived block heading missing"
grep -q 'old work from terminal 1' wiki/archive/handoff-blocks.md || fail "archived block body missing"
grep -q "Archived $TODAY from wiki/handoff.md" wiki/archive/handoff-blocks.md || fail "archive date line missing"

! grep -q 'Claude Code (t1)' wiki/handoff.md || fail "stale block still in wiki/handoff.md"
expected_after="$(cat <<EOF
---
title: Handoff
updated: $TODAY
---
# Handoff

Keep one block per terminal.

## Gemini (t2)
- Updated: $TODAY
- Done: active work from terminal 2
- Pending: finish review
EOF
)"
[ "$(cat wiki/handoff.md)" = "$expected_after" ] || fail "preamble or kept block changed: $(cat wiki/handoff.md)"

out="$($PY wiki-system/scripts/lint)"
grep -q ' 0 error(s), 0 warning(s)' <<<"$out" || fail "lint after archive failed: $out"
! grep -q 'handoff-blocks.md' <<<"$out" || fail "stale NOTE remained after archive: $out"

g add -A && g commit -qm "archive stale handoff block" || fail "pre-commit guard blocked archiving stale handoff block"

# Second archive appends without overwriting the first archived block
printf '\n## Codex (t3)\n- Updated: %s\n- Done: second old block\n' "$OLDER_DATE" >> wiki/handoff.md
g add wiki/handoff.md && g commit -qm "add second stale block"
bash wiki-system/scripts/cleanup --apply >/dev/null
grep -q '^## Claude Code (t1)$' wiki/archive/handoff-blocks.md && grep -q '^## Codex (t3)$' wiki/archive/handoff-blocks.md || fail "second archive did not append cleanly"
g add -A && g commit -qm "archive second stale handoff block" || fail "pre-commit guard blocked second archive"

[ ! -e wiki-system/scripts/__pycache__ ] || fail "scripts wrote wiki-system/scripts/__pycache__ into the project"

echo; echo "ALL BLOCK TESTS PASSED"
