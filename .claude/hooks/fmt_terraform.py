#!/usr/bin/env python3
"""PostToolUse hook for Write and Edit: formats a Terraform file after each change.

Runs terraform fmt on the edited .tf or .tfvars file, so the CI format check
passes. Does nothing when Terraform isn't installed on this computer.
"""
import json
import shutil
import subprocess
import sys


def main() -> None:
    try:
        data = json.load(sys.stdin)
    except ValueError:
        return
    path = (data.get("tool_input") or {}).get("file_path") or ""
    terraform = shutil.which("terraform") or shutil.which("tofu")
    if terraform and path.endswith((".tf", ".tfvars")):
        subprocess.run([terraform, "fmt", path], capture_output=True, timeout=30)


if __name__ == "__main__":
    main()
