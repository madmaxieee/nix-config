#!/usr/bin/env python3
"""Inject Rex's SessionStart prompt into Antigravity CLI conversations.

Rex's built-in agent integrations only configure Claude Code, Codex, OpenCode,
and Pi. This hook bridges `rex __internal session-start` into Antigravity's
SessionStart hook JSON contract so new conversations learn their REX_SESSION /
REX_BLOCK and name the Rex session after the task.

Usage (from ~/.gemini/config/hooks.json SessionStart):
  agy-session-start.py
"""

from __future__ import annotations

import json
import os
import shutil
import subprocess
import sys
from pathlib import Path


def is_subagent(payload: dict[str, object]) -> bool:
    if payload.get("parentConversationId") or payload.get("isBattleMode"):
        return True
    conv_id = payload.get("conversationId")
    root_id = payload.get("rootConversationId")
    if isinstance(conv_id, str) and isinstance(root_id, str) and conv_id and root_id:
        return root_id != conv_id
    return False


def find_rex() -> str | None:
    rex_bin_dir = os.environ.get("REX_BIN_DIR")
    if rex_bin_dir:
        candidate = Path(rex_bin_dir) / "rex"
        if candidate.is_file() and os.access(candidate, os.X_OK):
            return str(candidate)
    found = shutil.which("rex")
    if found:
        return found
    fallback = Path.home() / ".local" / "bin" / "rex"
    if fallback.is_file() and os.access(fallback, os.X_OK):
        return str(fallback)
    return None


def session_start_text() -> str | None:
    if not os.environ.get("REX_SESSION") or not os.environ.get("REX_BLOCK"):
        return None
    rex = find_rex()
    if not rex:
        return None
    res = subprocess.run(
        [rex, "__internal", "session-start", "--feature-session-naming=true"],
        text=True,
        capture_output=True,
        timeout=3,
        check=False,
    )
    if res.returncode != 0:
        return None
    text = res.stdout.strip()
    return text or None


def main() -> int:
    try:
        raw = sys.stdin.read()
        payload = json.loads(raw) if raw.strip() else {}
    except (OSError, ValueError):
        print("{}")
        return 0

    if not isinstance(payload, dict) or is_subagent(payload):
        print("{}")
        return 0

    try:
        text = session_start_text()
    except (OSError, subprocess.SubprocessError):
        text = None

    if text:
        print(json.dumps({"injectSteps": [{"systemMessage": {"systemMessage": text}}]}))
    else:
        print("{}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
