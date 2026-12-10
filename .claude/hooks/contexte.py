#!/usr/bin/env python3
"""SessionStart hook: tells the agent where it is before it starts working.

Adds the current branch to the session's context, and a warning when that
branch is main, where nobody works directly.
"""
import json
import subprocess


def git(*args: str) -> str:
    try:
        return subprocess.run(["git", *args], capture_output=True, text=True, timeout=5).stdout.strip()
    except (OSError, subprocess.SubprocessError):
        return ""


def main() -> None:
    branch = git("branch", "--show-current")
    if not branch:
        return
    lines = [f"Current branch: {branch}."]
    if branch in ("main", "master"):
        lines.append("This is main: create a branch (feat/..., fix/..., docs/...) before changing anything.")
    changed = git("status", "--porcelain")
    if changed:
        lines.append(f"{len(changed.splitlines())} file(s) have uncommitted changes; some may be a person's work in progress.")
    print(json.dumps({"hookSpecificOutput": {"hookEventName": "SessionStart", "additionalContext": " ".join(lines)}}))


if __name__ == "__main__":
    main()
