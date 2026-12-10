# CLAUDE.md

Rules for AI coding agents (Claude Code and others) that work in this repository. People follow the same rules. Commit messages follow [CONTRIBUTING.md](CONTRIBUTING.md).

## What this repository is

The whole infrastructure of the Centre de divertissement de l'Estrie, a school project of team 004 at the Cégep de Sherbrooke. One Proxmox server, `pve`, runs a pfSense firewall, Linux VMs created by Terraform and configured by Ansible, Windows servers, a k3s cluster and connected devices.

| Folder | What it holds |
| ------ | ------------- |
| `terraform/` | The firewall VM and the Linux VMs (`hosts.tf`) |
| `ansible/` | One playbook per service, roles in `ansible/roles/`, encrypted secrets in `vault.yml` files |
| `k8s/web/` | The public website on k3s |
| `scripts/`, `proxmox/`, `windows/`, `esp32/` | Individual scripts, services that run on `pve`, Windows helpers, ESP32 code |
| `docs/` | Planning documents, the network log (`10-network-log.md`), one guide per service in `docs/guides/`, demos, and the final report in `docs/final/` |

## The live infrastructure is the source of truth

- Check a fact on the machine before you write it in a document. When the documentation and the infrastructure disagree, fix the documentation or report the gap.
- Never claim something you didn't verify, such as a review that didn't happen or a test that didn't run. Say what you checked and how.

## How a change reaches the infrastructure

1. Work on a branch (`feat/…`, `fix/…`, `docs/…`, `ci/…`), never on `main`. A network change (address, VLAN, port, firewall rule) updates the network log, `docs/10-network-log.md`, in the same commit.
2. Open a pull request. The checks below run on it and must pass.
3. A person says "merge it". An agent never merges on its own.
4. On `ctrl-iac` (LXC 110, `ssh ctrl-iac`), in `/root/entertainment-center-infra`: pull, then `terraform plan` or `ansible-playbook --check --diff` before the real run. The `apply-change` skill describes each step.
5. Verify on the machine, then record what you verified, with the date, in the service's guide in `docs/guides/`.

Terraform and Ansible run only from `ctrl-iac`, where the Terraform state, the SSH keys and the vault password are.

## Safety rules

- **Proxmox is read-only** unless a person allows the change. `qm`, `pct` and `pvesh` commands that change something need that permission first.
- **Secrets stay out of the repository and out of the conversation.** Generated passwords are in `/root/.cde-secrets/` on `ctrl-iac`, Ansible secrets in encrypted `vault.yml` files (a person edits them with `ansible-vault edit` on `ctrl-iac`), ESP32 secrets in `esp32/*/secrets.py`, which git ignores. Use them through files and variables, without printing them.
- **No destructive shortcuts:** no `terraform destroy`, no `qm destroy` or `pct destroy`, no force push (`--force-with-lease` on your own branch is fine). Removing a host goes through a reviewed change to `terraform/hosts.tf`.
- **Other people's devices need their owner's consent.** The Raspberry Pi `lilguy` (10.10.60.2) belongs to N.-A. Anillo: ask him before logging in.
- **The cégep's network isn't ours.** Don't scan 10.85.0.0/16 beyond our own hosts.

## Guardrails in this repository

| Where | What it does |
| ----- | ------------ |
| `.claude/settings.json` | Denies reading `.env`, Terraform states and ESP32 secrets; asks before `gh pr merge` and `terraform apply`; runs the hooks below |
| `.claude/hooks/garde_bash.py` | Before each shell command: blocks pushes to `main`, force pushes, `terraform destroy`, destroying VMs or storage on `pve`, and printing secrets; asks before a merge, a `terraform apply`, a change on `pve`, a login to `lilguy`, a push whose destination is in a variable, and code built at run time (`eval`, a pipe into a shell). It reads the whole command, including what is sent through `ssh` |
| `.claude/hooks/garde_fichiers.py` | Before each file edit: blocks private keys and access tokens, Terraform state files and hand edits of encrypted vault files |
| `.claude/hooks/fmt_terraform.py` | After each edit of a `.tf` file: runs `terraform fmt` |
| `.claude/hooks/contexte.py` | At the start of a session: tells the agent the current branch, and warns when it is `main` |
| `.claude/hooks/test_hooks.py` | Tests the hooks; CI runs it |
| `.claude/skills/` | `apply-change` (from a merged pull request to the infrastructure) and `audit-infra` (read-only comparison of the docs with the live infrastructure) |
| `.github/workflows/checks.yml` | The checks below, on every pull request and on `main` |
| GitHub ruleset on `main` | Changes reach `main` only through a pull request whose 5 CI jobs pass. No force push, no deletion, and nobody can bypass it. No review is required |
| GitHub push protection | GitHub refuses a push that contains a known kind of secret, such as an access token or an API key |

The hooks only run in Claude Code, and they match the text of a command: a command built at run time can hide what it does, so those go to a person. The GitHub rules apply to everyone, with or without an agent.

The hooks need Python 3. If it is missing, Claude Code shows a hook error and the command runs unchecked.

## Checks

CI runs these. Run the ones that match your change before you open a pull request.

| Check | Command |
| ----- | ------- |
| Terraform | `terraform fmt -check -recursive terraform/`, then `terraform -chdir=terraform init -backend=false` and `terraform -chdir=terraform validate` |
| Ansible | `ansible-playbook -i localhost, --syntax-check <playbook>` for each playbook in `ansible/`, then `ansible-lint --offline --profile min ./*.yml roles` |
| Secrets | `gitleaks git --redact` |
| Scripts | `shellcheck -S warning -e SC1090,SC1091` on shell scripts, a Python syntax check, `php -l` on the website's PHP files |
| Kubernetes | `kubeconform -strict -ignore-missing-schemas -ignore-filename-pattern kustomization k8s/web/*.yaml` |
| Hooks | `python3 .claude/hooks/test_hooks.py` |
| Commits | The pull request title and each commit follow Conventional Commits, first line of 72 characters or fewer |
| Forbidden files | No `.env`, Terraform state or variables file, `secrets.py`, private key or certificate bundle in the repository |

## Writing

- Documentation and commit messages are in English, like the rest of the repository. Ansible task names and some comments are in French: keep the language of the file you edit. The course deliverables in `docs/final/` are in French.
- Documents state facts with their date ("on December 9"), not plans presented as done.
- Commits made with an AI assistant keep their `Co-Authored-By:` trailer, so the team can measure its use of AI.
