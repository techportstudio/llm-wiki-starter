"""Handoff blocks: one block per terminal in wiki/handoff.md (kit 0.9).

When several tools or terminals work on one project, each keeps its own block:

    ## Claude Code (t5)
    - Updated: 2026-12-14
    - Done: ...

The terminal name comes from LLM_WIKI_TERMINAL (set by a terminal host such as a voice or
web terminal). Without it, or in a handoff without blocks, everything works as before.
Used by hooks/session-memory, lint and cleanup. Standard library only."""
from __future__ import annotations

import datetime as dt
import hashlib
import os
import re

HEADING = re.compile(r"^## (?P<tool>[^\n()]+?) \((?P<terminal>[^()\n]+)\)[ \t]*$", re.M)
UPDATED = re.compile(r"(?m)^\s*-?\s*Updated:\s*(\d{4}-\d{2}-\d{2})")
NAME = re.compile(r"[^A-Za-z0-9 ._-]")


def terminal_name(env=None) -> str:
    """This terminal's name from LLM_WIKI_TERMINAL ('' when not set), made safe for a heading."""
    raw = (env if env is not None else os.environ).get("LLM_WIKI_TERMINAL", "")
    return NAME.sub("", raw).strip()[:40]


class Block:
    def __init__(self, heading: str, tool: str, terminal: str, body: str):
        self.heading, self.tool, self.terminal, self.body = heading, tool.strip(), terminal.strip(), body

    @property
    def text(self) -> str:
        return (self.heading + "\n" + self.body).rstrip()

    @property
    def updated(self):
        m = UPDATED.search(self.body)
        try:
            return dt.date.fromisoformat(m.group(1)) if m else None
        except ValueError:
            return None

    def stale(self, days: int, today=None) -> bool:
        """Older than `days` days (no Updated line counts as fresh: nothing to judge by)."""
        if not days or self.updated is None:
            return False
        return ((today or dt.date.today()) - self.updated).days > days

    def lines(self) -> int:
        return len([l for l in self.text.splitlines() if l.strip()])


def parse(text: str):
    """(preamble, blocks). A handoff without block headings gives (text, [])."""
    found = list(HEADING.finditer(text))
    if not found:
        return text, []
    blocks = []
    for i, m in enumerate(found):
        end = found[i + 1].start() if i + 1 < len(found) else len(text)
        blocks.append(Block(m.group(0).rstrip(), m.group("tool"), m.group("terminal"), text[m.end():end].strip("\n")))
    return text[:found[0].start()].rstrip(), blocks


def own(blocks, terminal: str):
    """This terminal's block (matched by the name in brackets), or None."""
    t = terminal.lower()
    return next((b for b in blocks if t and b.terminal.lower() == t), None)


def digest(block) -> str:
    """Fingerprint of a block's text: tells whether the terminal rewrote its block in a session."""
    return hashlib.sha256((block.text if block else "").encode("utf-8")).hexdigest()[:16]


def too_long(text: str, max_lines: int, max_chars: int):
    """Over-limit messages. With blocks, the limits apply to each block; without, to the page."""
    pre, blocks = parse(text)
    parts = [(b.heading.lstrip("# "), b.text) for b in blocks] or [("wiki/handoff.md", text)]
    out = []
    for name, body in parts:
        n_lines, n_chars = len([l for l in body.splitlines() if l.strip()]), len(body)
        if (max_lines and n_lines > max_lines) or (max_chars and n_chars > max_chars):
            out.append(f"{name}: {n_lines} lines, {n_chars} characters")
    return out


def for_start(text: str, terminal: str, stale_days: int, today=None):
    """The handoff as shown at session start: this terminal's block first and in full, other
    current blocks after it, blocks older than stale_days as one line each. Without blocks: as is."""
    pre, blocks = parse(text)
    if not blocks:
        if not terminal:
            return text
        return (f"(This terminal: {terminal}. Several terminals can work here: write your handoff as the "
                f"block `## <tool> ({terminal})` with `- Updated: YYYY-MM-DD`, and leave other blocks as they are.)"
                + "\n\n" + text)
    mine = own(blocks, terminal)
    out = [pre] if pre.strip() else []
    if terminal:
        out.append(f"(This terminal: {terminal}. Overwrite only the block `## <tool> ({terminal})`"
                   + ("; it has none yet, add it." if not mine else ".") + ")")
    ordered = ([mine] if mine else []) + [b for b in blocks if b is not mine]
    for b in ordered:
        if b is not mine and b.stale(stale_days, today):
            out.append(f"{b.heading} - last updated {b.updated}, older than {stale_days} days (not shown)")
        else:
            out.append(b.text)
    return "\n\n".join(out)
