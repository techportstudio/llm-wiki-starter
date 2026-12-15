#!/usr/bin/env bash
# Standalone test for wiki-system/scripts/memory-commit (Phase 4 / P9 opt-in auto-commit).
# Run locally with: bash tests/memory-commit.sh
set -euo pipefail
KIT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
export LLM_WIKI_SETTINGS="$TMP/settings"
export LLM_WIKI_ALLOW_TEST=1
unset LLM_WIKI_TERMINAL
PY="bash $KIT/wiki-system/scripts/py"
step() { echo; echo "== $*"; }
fail() { echo "FAIL: $*" >&2; exit 1; }
g() { git -c user.name=Tester -c user.email=tester@example.com "$@"; }

step "setup project with local bare remote"
git init --bare -q "$TMP/remote.git"
bash "$KIT/scripts/new-project" --name mc-test --type web-app --owner Tester --dest "$TMP/p" --git >/dev/null
cd "$TMP/p"
g add -A && g commit -qm "initial"
g remote add origin "$TMP/remote.git"
BRANCH="$(git rev-parse --abbrev-ref HEAD)"
g push -q -u origin "$BRANCH"

step "default off: auto_commit_memory: false does nothing"
echo "- note 1" >> wiki/log.md
out="$($PY wiki-system/scripts/memory-commit --dry-run --allow-local-remote --min-idle 0)"
grep -q 'not true' <<<"$out" || fail "expected opt-in skip: $out"
$PY wiki-system/scripts/memory-commit --allow-local-remote --min-idle 0
[ -n "$(git status --porcelain wiki/log.md)" ] || fail "committed when auto_commit_memory was false"

step "opt-in enabled: skips when modified within min-idle"
sed -i.bak 's/auto_commit_memory: false/auto_commit_memory: true/' config.yaml && rm -f config.yaml.bak
g add config.yaml && g commit -qm "enable auto_commit_memory" && g push -q origin "$BRANCH"
echo "- note 2" >> wiki/log.md
out="$($PY wiki-system/scripts/memory-commit --allow-local-remote --min-idle 60)"
grep -q 'recently modified' <<<"$out" || fail "did not skip recently edited wiki file: $out"
[ -n "$(git status --porcelain wiki/log.md)" ] || fail "committed recently edited file"

step "skips when a non-wiki file is staged"
mkdir -p src && echo "code" > src/app.py && g add src/app.py
out="$($PY wiki-system/scripts/memory-commit --allow-local-remote --min-idle 0)"
grep -q 'non-wiki file' <<<"$out" || fail "did not skip with staged code: $out"
[ -n "$(git status --porcelain wiki/log.md)" ] || fail "committed while code was staged"
g reset -q HEAD -- src/app.py

step "skips when git is busy (index.lock)"
GDIR="$(git rev-parse --git-dir)"
touch "$GDIR/index.lock"
out="$($PY wiki-system/scripts/memory-commit --allow-local-remote --min-idle 0)"
rm -f "$GDIR/index.lock"
grep -q 'git is busy' <<<"$out" || fail "did not skip when index.lock present: $out"

step "commits ONLY wiki/ and pushes, leaving unstaged code and raw/ untouched"
mkdir -p raw && echo "raw data" > raw/new.txt
out="$($PY wiki-system/scripts/memory-commit --allow-local-remote --min-idle 0)"
grep -q 'committed 1 wiki file' <<<"$out" || fail "did not commit wiki file: $out"
grep -q "pushed to origin/$BRANCH" <<<"$out" || fail "did not push: $out"
[ -z "$(git status --porcelain wiki/log.md)" ] || fail "wiki/log.md still dirty after commit"
[ -n "$(git status --porcelain src/app.py)" ] || fail "unstaged src/app.py was accidentally committed"
[ -n "$(git status --porcelain raw/new.txt)" ] || fail "raw/new.txt was accidentally committed"
committed_files="$(git show --name-only --format= HEAD)"
[ "$committed_files" = "wiki/log.md" ] || fail "commit included non-wiki files: $committed_files"
rm -f src/app.py raw/new.txt

step "pre-commit secret scan blocks fake key inside wiki/"
FAKE_KEY="AKIA""Z9X8C7V6B5N4M3K2"
printf '\n- leaked: %s\n' "$FAKE_KEY" >> wiki/log.md
if $PY wiki-system/scripts/memory-commit --allow-local-remote --min-idle 0 >/dev/null 2>&1; then
  fail "memory-commit allowed a fake AWS key!"
fi
# Index must stay clean after failed commit
[ -z "$(git diff --cached --name-only)" ] || fail "failed commit left files staged"
g checkout -- wiki/log.md

step "refused push keeps local commit and leaves one-line note for next start"
# Advance remote independently so non-force push is rejected
git clone -q "$TMP/remote.git" "$TMP/other"
( cd "$TMP/other" && echo "remote" > README.md && g add README.md && g commit -qm "remote ahead" && g push -q origin "$BRANCH" )
echo "- local memory update" >> wiki/log.md
out="$($PY wiki-system/scripts/memory-commit --allow-local-remote --min-idle 0 2>&1)"
grep -q 'push refused' <<<"$out" || fail "expected push refused message: $out"
[ -z "$(git status --porcelain wiki/log.md)" ] || fail "local commit was not kept after refused push"
[ -f .claude/state/memory-push-failed.txt ] || fail "missing memory-push-failed.txt note"
start_out="$(echo '{"session_id":"p"}' | CLAUDE_PROJECT_DIR="$TMP/p" $PY wiki-system/scripts/hooks/session-memory start)"
grep -q 'git push to origin/' <<<"$start_out" || fail "session-memory start did not show push failure note: $start_out"

step "clearing push failure note once push succeeds"
g pull --rebase -q origin "$BRANCH"
echo "- after pull" >> wiki/log.md
$PY wiki-system/scripts/memory-commit --allow-local-remote --min-idle 0 >/dev/null
[ ! -f .claude/state/memory-push-failed.txt ] || fail "memory-push-failed.txt was not cleared after successful push"

step "P9 push scope: refuses to push if branch has unpushed non-wiki commits"
mkdir -p src && echo "unpushed code" > src/wip.py
g add src/wip.py && g commit -qm "local wip code"
echo "- memory with local code ahead" >> wiki/log.md
out="$($PY wiki-system/scripts/memory-commit --allow-local-remote --min-idle 0 2>&1)"
grep -q 'unpushed non-wiki changes' <<<"$out" || fail "did not block push with unpushed code commit: $out"
[ "$(git rev-parse HEAD)" != "$(git rev-parse origin/$BRANCH)" ] || fail "pushed non-wiki code commit!"
g push -q origin "$BRANCH"
# Next clean run clears the stale push-failure note automatically
$PY wiki-system/scripts/memory-commit --allow-local-remote --min-idle 0 >/dev/null
[ ! -f .claude/state/memory-push-failed.txt ] || fail "stale push failure note not cleared after manual push"

step "refuses non-executable pre-commit hook and evil github.com substring URL"
chmod -x .git/hooks/pre-commit
if $PY wiki-system/scripts/memory-commit --allow-local-remote --min-idle 0 >/dev/null 2>&1; then
  fail "accepted non-executable pre-commit hook"
fi
chmod +x .git/hooks/pre-commit
$PY -c '
import importlib.machinery, importlib.util
loader = importlib.machinery.SourceFileLoader("mc", "wiki-system/scripts/memory-commit")
spec = importlib.util.spec_from_loader("mc", loader)
mod = importlib.util.module_from_spec(spec); loader.exec_module(mod)
assert mod.parse_github_repo("https://github.com/owner/repo.git") == "owner/repo"
assert mod.parse_github_repo("git@github.com:owner/repo.git") == "owner/repo"
assert mod.parse_github_repo("https://github.com.evil.io/owner/repo") == ""
' || fail "parse_github_repo host check failed"

echo; echo "ALL MEMORY-COMMIT TESTS PASSED"
