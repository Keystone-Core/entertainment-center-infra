#!/usr/bin/env python3
"""PreToolUse hook for Write and Edit: keeps secrets and encrypted files safe.

Blocks the edit when:
- the new text contains a private key or a known kind of access token;
- the file is a Terraform state, which only Terraform writes;
- the file is encrypted with ansible-vault, which an editor would corrupt.

Tests: python3 .claude/hooks/test_hooks.py (also run by CI).
"""
import json
import os
import re
import sys

SECRETS = [
    (r"-----BEGIN [A-Z ]*PRIVATE KEY-----", "a private key"),
    (r"\bghp_[A-Za-z0-9]{36}\b|\bgithub_pat_[A-Za-z0-9_]{60,}\b|\bgh[osru]_[A-Za-z0-9]{36}\b", "a GitHub token"),
    (r"\bsk-ant-[A-Za-z0-9_-]{20,}", "an Anthropic API key"),
    (r"\bAKIA[0-9A-Z]{16}\b", "an AWS access key"),
    (r"\bxox[abprs]-[A-Za-z0-9-]{10,}", "a Slack token"),
]


def deny(reason: str) -> None:
    print(json.dumps({"hookSpecificOutput": {
        "hookEventName": "PreToolUse",
        "permissionDecision": "deny",
        "permissionDecisionReason": reason,
    }}))
    sys.exit(0)


def main() -> None:
    try:
        data = json.load(sys.stdin)
    except ValueError:
        sys.exit(0)
    entry = data.get("tool_input") or {}
    path = entry.get("file_path") or entry.get("notebook_path") or ""

    if re.search(r"\.tfstate(\.backup)?$", path):
        deny("Terraform state files are written by Terraform only, on ctrl-iac.")

    try:
        with open(path, "rb") as f:
            if f.read(14) == b"$ANSIBLE_VAULT":
                deny(f"{os.path.basename(path)} is encrypted with ansible-vault: a person edits it with "
                     "ansible-vault edit on ctrl-iac.")
    except OSError:
        pass  # New file, or not readable: nothing to protect yet.

    texts = [entry.get("content"), entry.get("new_string"), entry.get("new_source")]
    texts += [e.get("new_string") for e in entry.get("edits") or [] if isinstance(e, dict)]
    text = "\n".join(t for t in texts if isinstance(t, str))
    for pattern, what in SECRETS:
        if re.search(pattern, text):
            deny(f"The new text contains {what}. Secrets stay out of files the agent writes: keep them in "
                 "/root/.cde-secrets on ctrl-iac or in a vault.yml (CLAUDE.md).")


if __name__ == "__main__":
    main()
