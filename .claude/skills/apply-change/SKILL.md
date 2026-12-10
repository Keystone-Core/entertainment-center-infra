---
name: apply-change
description: Take a merged change from this repository to the live infrastructure through ctrl-iac (Terraform, Ansible or k3s), with a dry run first and a check on the machine afterwards. Use when a pull request that touches terraform/, ansible/ or k8s/ has been merged and must be applied, or when someone asks to deploy or apply a change.
---

# Apply a merged change

The infrastructure changes only from `ctrl-iac` (LXC 110, `ssh ctrl-iac`), in `/root/entertainment-center-infra`. Every step below reports what it found before going on. Stop and ask a person whenever something doesn't match what the pull request says.

## 1. Check that the change is merged

```sh
gh pr view <number> --json state,mergeCommit
```

Apply only what is in `main`. If a person asks to test an unmerged branch, say so in the report.

## 2. Bring the clone on ctrl-iac up to date, without losing local work

```sh
ssh ctrl-iac 'cd /root/entertainment-center-infra && git status --short --branch && git log --oneline origin/main..HEAD'
```

If the clone is on another branch, has uncommitted changes or has commits that aren't pushed, **stop**: that is someone's work. Report it and ask before switching branches. Otherwise:

```sh
ssh ctrl-iac 'cd /root/entertainment-center-infra && git switch main && git pull --ff-only'
```

## 3. Dry run

| Change in | Dry run, on ctrl-iac |
| --------- | -------------------- |
| `terraform/` | `terraform -chdir=terraform plan -out=plan.tfplan` |
| `ansible/` | `cd ansible && ansible-playbook <service>.yml --check --diff` |
| `k8s/web/` | `kubectl diff -k k8s/web` |

Read the result. A Terraform plan that **destroys or replaces** a VM, or an Ansible diff that touches more than the pull request describes, goes back to a person before anything runs.

## 4. Apply

- Terraform: `terraform -chdir=terraform apply plan.tfplan`. The `garde_bash.py` hook asks a person to confirm.
- Ansible: the same command without `--check`. Run it a second time: it must end with `changed=0`.
- k3s: `kubectl apply -k k8s/web`, then `kubectl -n web get pods`.

## 5. Verify on the machine

Check the service itself, not only the tool's exit code. For example, `systemctl is-active <service>` on the host, the HTTPS page through `proxy01`, the Netdata alerts on `mon01` (`curl -s http://10.10.20.22:19999/api/v1/alarms`), or a test call for the phones.

## 6. Document

In a new pull request, record what you verified, with the date, in the service's guide in `docs/guides/`. A network change (address, VLAN, firewall rule, port) should already have its line in `docs/10-network-log.md` from the merged pull request; if it doesn't, add it.

## 7. Report

Say what was applied, from which commit, what the dry run showed, what you verified on the machine, and what you didn't verify.
