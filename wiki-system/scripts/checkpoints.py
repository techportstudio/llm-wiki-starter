"""Checkpoints: a small black box per terminal, so a chat closed without an end loses nothing.

Kit 0.10. Used by hooks/session-memory (Claude Code and, through agy-hook, Antigravity CLI).
No AI, no network, no tokens. Every checkpoint is a NEW file; earlier ones are never changed,
and wiki/handoff.md is never touched. Files live in .claude/state/checkpoints/<terminal>/
(outside git), readable only by the owner's account, key-like text blanked.
"""
import datetime as dt
import json
import os
import re
import time
from pathlib import Path

TAIL_BYTES = 131072          # read only the end of the chat history: fast on long chats
MAX_FILE_CHARS = 4000        # one checkpoint stays small
MAX_MESSAGE_CHARS = 300

# Key-like text is blanked before anything is written. Narrow on purpose: values, not words.
SECRETS = [
    re.compile(r"(?i)\b(sk|pk|rk)-[A-Za-z0-9_\-]{16,}"),
    re.compile(r"\bAKIA[0-9A-Z]{16}\b"),
    re.compile(r"\bAIza[0-9A-Za-z_\-]{30,}"),
    re.compile(r"\bgh[pousr]_[A-Za-z0-9]{30,}"),
    re.compile(r"\bxox[abprs]-[A-Za-z0-9\-]{10,}"),
    re.compile(r"\beyJ[A-Za-z0-9_\-]{10,}\.[A-Za-z0-9_\-]{10,}\.[A-Za-z0-9_\-]{10,}"),    # JWT
    re.compile(r"(?i)\bbearer\s+[A-Za-z0-9._\-]{16,}"),
    re.compile(r"-----BEGIN [A-Z ]*PRIVATE KEY-----[\s\S]*?(-----END [A-Z ]*PRIVATE KEY-----|$)"),
    re.compile(r"(?i)\b([a-z][a-z0-9+.\-]*://)[^\s:/@]+:[^\s@/]+@"),                    # user:pass@
    re.compile(r"(?im)^(\s*(?:export\s+)?[A-Z][A-Z0-9_]*(?:KEY|TOKEN|SECRET|PASSWORD|PASS|PWD)[A-Z0-9_]*\s*=\s*)\S+"),
    re.compile(r"(?i)\b(password|passwd|pwd|api[_-]?key|secret|token)\s*[:=]\s*\S{6,}"),
]
EDIT_TOOLS_CLAUDE = {"Edit", "Write", "MultiEdit", "NotebookEdit"}
EDIT_TOOLS_AGY = {"write_file", "edit_file", "replace_file_content", "multi_replace_file_content"}


def redact(text):
    for rx in SECRETS:
        if rx.groups and rx.pattern.startswith("(?im)^"):
            text = rx.sub(lambda m: m.group(1) + "[hidden]", text)
        elif "://" in rx.pattern:
            text = rx.sub(lambda m: m.group(1) + "[hidden]@", text)
        else:
            text = rx.sub("[hidden]", text)
    return text


def short(text, n=MAX_MESSAGE_CHARS):
    text = re.sub(r"\s+", " ", text or "").strip()
    return text if len(text) <= n else text[: n - 1] + "…"


def _tail_records(path):
    try:
        with open(path, "rb") as fh:
            size = fh.seek(0, os.SEEK_END)
            fh.seek(max(0, size - TAIL_BYTES))
            raw = fh.read().decode("utf-8", errors="replace")
    except OSError:
        return []
    lines = raw.splitlines()
    if len(raw.encode("utf-8", errors="replace")) >= TAIL_BYTES and lines:
        lines = lines[1:]   # the first line may be cut in half
    out = []
    for line in lines:
        try:
            rec = json.loads(line)
        except ValueError:
            continue
        if isinstance(rec, dict):
            out.append(rec)
    return out


def _text_of(content):
    if isinstance(content, str):
        return content
    if isinstance(content, list):
        return " ".join(c.get("text", "") for c in content if isinstance(c, dict) and c.get("type") == "text")
    return ""


def _strip_system(text):
    text = re.sub(r"(?s)<system-reminder>.*?</system-reminder>", " ", text)
    text = re.sub(r"(?s)<SYSTEM_MESSAGE>.*?</SYSTEM_MESSAGE>", " ", text)
    text = re.sub(r"</?USER_REQUEST>", " ", text)
    return text


def read_chat(transcript_path, harness=""):
    """(owner messages, last AI reply, files the AI edited) from the end of a chat history.

    Claude Code: records with type user/assistant. Antigravity CLI: type USER_INPUT and
    PLANNER_RESPONSE; its tool calls are in transcript_full.jsonl next to transcript.jsonl.
    """
    owner, reply, edited = [], "", []
    if not transcript_path:
        return owner, reply, edited
    path = Path(transcript_path)
    records = _tail_records(path)
    agy = harness == "agy" or any(r.get("type") in ("USER_INPUT", "PLANNER_RESPONSE") for r in records[:20])
    if agy:
        full = path.with_name("transcript_full.jsonl")
        if full.exists():
            records = _tail_records(full)
        for r in records:
            if r.get("type") == "USER_INPUT" and r.get("source", "USER_EXPLICIT") == "USER_EXPLICIT":
                t = _strip_system(r.get("content") or "").strip()
                if t:
                    owner.append(t)
            elif r.get("type") == "PLANNER_RESPONSE":
                t = (r.get("content") or "").strip()
                if t:
                    reply = t
                for call in r.get("tool_calls") or []:
                    if isinstance(call, dict) and call.get("name") in EDIT_TOOLS_AGY:
                        p = (call.get("args") or {}).get("Path") or (call.get("args") or {}).get("TargetFile")
                        if p:
                            edited.append(str(p))
    else:
        for r in records:
            msg = r.get("message") or {}
            if r.get("type") == "user" and not r.get("isMeta"):
                content = msg.get("content")
                if isinstance(content, list) and any(isinstance(c, dict) and c.get("type") == "tool_result" for c in content):
                    continue
                t = _strip_system(_text_of(content)).strip()
                if t and not t.startswith("<command-") and not t.startswith("<local-command"):
                    owner.append(t)
            elif r.get("type") == "assistant":
                content = msg.get("content") or []
                t = _text_of(content).strip()
                if t:
                    reply = t
                for c in content if isinstance(content, list) else []:
                    if isinstance(c, dict) and c.get("type") == "tool_use" and c.get("name") in EDIT_TOOLS_CLAUDE:
                        p = (c.get("input") or {}).get("file_path") or (c.get("input") or {}).get("notebook_path")
                        if p:
                            edited.append(str(p))
    seen, files = set(), []
    for p in edited:
        if p not in seen:
            seen.add(p)
            files.append(p)
    return owner, reply, files


def folder(state, terminal):
    return Path(state) / "checkpoints" / (terminal or "default")


def _rel(p, root):
    try:
        return Path(p).resolve().relative_to(Path(root).resolve()).as_posix()
    except (ValueError, OSError):
        return str(p)


def write(state, root, terminal, session_id, transcript_path, harness, changed, minutes, now=None):
    """Write a new checkpoint if the last one of this terminal and session is older than
    `minutes`. Returns its path, or None. Never raises."""
    try:
        if not minutes or minutes <= 0:
            return None
        now = now or time.time()
        d = folder(state, terminal)
        sid = re.sub(r"[^A-Za-z0-9]", "", session_id or "")[:8] or "nosid"
        stamp = d / f".last-{sid}"
        if stamp.exists() and now - stamp.stat().st_mtime < minutes * 60:
            return None
        owner, reply, edited = read_chat(transcript_path, harness)
        mine = [_rel(p, root) for p in edited]
        others = [c for c in changed if c not in mine]
        if not owner and not changed and not mine:
            return None   # nothing happened yet
        when = dt.datetime.fromtimestamp(now)
        lines = [f"# Checkpoint {when:%Y-%m-%d %H:%M} ({terminal or 'this terminal'}, {harness or 'claude'})", ""]
        if owner:
            lines.append("Owner's last messages:")
            lines += [f"- {short(m)}" for m in owner[-3:]]
        if reply:
            lines += ["", f"AI's last reply (start): {short(reply, 400)}"]
        if mine:
            lines += ["", "Files this terminal's AI edited:"] + [f"- {m}" for m in mine[-20:]]
        if others:
            label = "Other changed files (changed by another terminal or by hand):" if mine or edited else "Changed files:"
            lines += ["", label] + [f"- {c}" for c in others[:20]]
        text = redact("\n".join(lines) + "\n")[:MAX_FILE_CHARS]
        d.mkdir(parents=True, exist_ok=True)
        try:
            os.chmod(d, 0o700)
        except OSError:
            pass
        out = d / f"{when:%Y-%m-%d-%H%M%S}-{sid}.md"
        fd = os.open(out, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
        with os.fdopen(fd, "w", encoding="utf-8") as fh:
            fh.write(text)
        stamp.write_text(str(now))
        return out
    except Exception:
        return None


def latest(state, terminal, after=0.0):
    """Newest checkpoint text of this terminal written after `after` (a time), or ''."""
    d = folder(state, terminal)
    try:
        files = sorted((p for p in d.glob("*.md") if p.stat().st_mtime > after), key=lambda p: p.stat().st_mtime)
    except OSError:
        return ""
    if not files:
        return ""
    try:
        return files[-1].read_text(encoding="utf-8", errors="replace")
    except OSError:
        return ""


def archive_old(state, days=30, now=None):
    """Move checkpoints older than `days` into checkpoints/archive/ (nothing deleted)."""
    now = now or time.time()
    base = Path(state) / "checkpoints"
    moved = 0
    for p in base.glob("*/*.md"):
        try:
            if now - p.stat().st_mtime > days * 86400 and p.parent.name != "archive":
                dest = base / "archive" / p.parent.name
                dest.mkdir(parents=True, exist_ok=True)
                p.rename(dest / p.name)
                moved += 1
        except OSError:
            continue
    return moved
