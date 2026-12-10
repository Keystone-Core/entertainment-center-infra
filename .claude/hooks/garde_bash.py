#!/usr/bin/env python3
"""PreToolUse hook for Bash: blocks or asks before risky commands.

Claude Code sends the tool call as JSON on stdin. This script answers with a
permission decision: "deny" blocks the command and tells the agent why, "ask"
hands the decision to the person at the keyboard. Anything else runs normally.

The rules read the whole command line, so they also catch a command sent
through ssh (for example ssh ctrl-iac 'terraform destroy'), which the
prefix rules in .claude/settings.json can't see.

They read text, not intent: a command built at run time (a variable, eval,
a decoded string piped into a shell) can hide what it does. Those cases go to
a person. The hard limits are on GitHub: main only accepts pull requests
whose checks pass, and push protection refuses known secrets.

Tests: python3 .claude/hooks/test_hooks.py (also run by CI). By hand:
  echo '{"tool_input": {"command": "git push origin main"}}' | python3 .claude/hooks/garde_bash.py
"""
import json
import re
import subprocess
import sys

# Commands that are never run by an agent in this repository.
DENY = [
    (r"\bgit\b[^;&|\n]*\bpush\b[^;&|\n]*[\s:+/](main|master)(?=$|[\s;&|)'\"])",
     "Pushing to main is not allowed: push a branch and open a pull request (CLAUDE.md)."),
    (r"\bgit\b[^;&|\n]*\bpush\b[^;&|\n]*(\s--force(?!-with-lease)\b|\s-f\b|\s\+\S)",
     "Force pushes are not allowed. On your own branch, use --force-with-lease."),
    (r"\bterraform\b[^;&|\n]*\s(destroy|-destroy)\b",
     "terraform destroy is not allowed: remove the host from terraform/hosts.tf in a reviewed pull request instead."),
    (r"\bterraform\b[^;&|\n]*\bstate\s+(rm|mv|push|replace-provider)\b",
     "Editing the Terraform state by hand is not allowed: a person does it on ctrl-iac."),
    (r"\b(qm|pct)\s+destroy\b|\bpvesh\s+delete\b|\bzfs\s+destroy\b|\bzpool\s+(destroy|labelclear)\b",
     "Destroying a VM, a container or storage on pve is not allowed: Proxmox is read-only for agents (CLAUDE.md)."),
    (r"\brm\s+-[a-zA-Z]*r[a-zA-Z]*\s+(-[a-zA-Z]+\s+)*(/|~|\$HOME|/root|/etc|/var)(/?\s|/?$)",
     "Recursive deletion of a system or home directory is not allowed."),
    (r"\b(cat|bat|less|more|head|tail|strings|xxd|od|base64)\b[^;&|\n]*(\.cde-secrets|\.vault_pass|(^|[\s/'\"])\.env\b|secrets\.py\b)",
     "Secrets must not be printed into the conversation. Use the file through its tool or variable (CLAUDE.md, safety rules)."),
    (r"\bansible-vault\s+(view|decrypt)\b",
     "Decrypting a vault into the conversation is not allowed. A person uses ansible-vault edit on ctrl-iac."),
]

# Commands that need a person to say yes first.
ASK = [
    (r"\bgh\s+pr\s+merge\b",
     "Merging needs an explicit \"merge it\" from a person."),
    (r"\bterraform\b[^;&|\n]*\sapply\b",
     "terraform apply changes VMs on pve. Check the plan, then confirm."),
    (r"\bqm\s+(set|stop|shutdown|reboot|reset|start|create|clone|resize|disk|move-disk|rollback|snapshot|delsnapshot|template|migrate)\b"
     r"|\bpct\s+(set|stop|shutdown|reboot|start|create|clone|resize|rollback|snapshot|delsnapshot|restore|migrate)\b"
     r"|\bpvesh\s+(set|create)\b",
     "This changes something on pve, which is read-only unless a person allows the change."),
    (r"\b(ssh|scp|sftp|rsync)\b[^;&|\n]*(10\.10\.60\.2\b|lilguy)",
     "lilguy (10.10.60.2) is N.-A. Anillo's Raspberry Pi: only with his consent."),
    (r"\bgit\b[^;&|\n]*\bpush\b[^;&|\n]*\$",
     "The destination of this push is in a variable, so this hook can't read it. A person checks it."),
    (r"\beval\b|\|\s*(sh|bash|zsh)\b",
     "This command runs code built at run time, which this hook can't read. A person checks it."),
]


def decide(decision: str, reason: str) -> None:
    print(json.dumps({"hookSpecificOutput": {
        "hookEventName": "PreToolUse",
        "permissionDecision": decision,
        "permissionDecisionReason": reason,
    }}))
    sys.exit(0)


def branch(cwd: str) -> str:
    try:
        return subprocess.run(["git", "branch", "--show-current"], cwd=cwd or None,
                              capture_output=True, text=True, timeout=5).stdout.strip()
    except (OSError, subprocess.SubprocessError):
        return ""


def main() -> None:
    try:
        data = json.load(sys.stdin)
    except ValueError:
        sys.exit(0)  # Not a tool call we understand: let Claude Code decide.
    command = (data.get("tool_input") or {}).get("command") or ""

    for pattern, reason in DENY:
        if re.search(pattern, command):
            decide("deny", reason)

    # A bare "git push" (or "git push origin HEAD") pushes the current branch: refuse it on main.
    if re.search(r"\bgit\s+push(\s+-\S+)*(\s+origin)?(\s+HEAD)?\s*($|[;&|])", command) \
            and branch(data.get("cwd", "")) in ("main", "master"):
        decide("deny", "You are on main: create a branch before pushing (CLAUDE.md).")

    for pattern, reason in ASK:
        if re.search(pattern, command):
            decide("ask", reason)


if __name__ == "__main__":
    main()
