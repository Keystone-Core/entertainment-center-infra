# pfSense Configuration Backup

[`scripts/pfbackup.py`](../../scripts/pfbackup.py) (task T5.1, by Nicolas-André Anillo) backs up `fw01`'s configuration every night from `ctrl-iac`. It copies `/cf/conf/config.xml` over SSH, keeps a copy only when the configuration changed, stores a SHA-256 fingerprint with each copy and logs the firewall rules and aliases that were added, removed or changed. It needs Python 3.10 or later and only uses the standard library.

| Item      | Value                                                                                         |
| --------- | --------------------------------------------------------------------------------------------- |
| Runs on   | `ctrl-iac` (LXC 110), from the clone `/root/entertainment-center-infra`                       |
| Source    | `admin@10.10.20.1` over SSH, with the key `/root/.ssh/pfsense_sauvegarde`                     |
| Copies    | `/root/sauvegardes-pfsense/config-<date>-<time>.xml`, readable by `root` only, each with a `.sha256` file |
| Retention | The last 30 copies; a configuration identical to the latest copy isn't stored again            |
| Schedule  | Every day at 02:00 UTC, in `root`'s crontab (line ending with `# cde-pfbackup`)                |
| Settings  | `/root/.config/cde-pfbackup/config.json`                                                      |
| Log       | `/root/.local/state/cde-pfbackup/journal.log` (rotated at 1 MB, five old files kept)          |

**A copy holds the firewall's secrets** (password hashes, certificates and keys). Never put one in this repository or paste it in a chat.

## Commands

From `ctrl-iac`, in `/root/entertainment-center-infra`. Without a command, the script opens a menu with the same actions.

```bash
python3 scripts/pfbackup.py sauvegarder               # back up now
python3 scripts/pfbackup.py lister                    # list the copies, with their number of rules and aliases
python3 scripts/pfbackup.py verifier                  # check each copy's fingerprint and XML
python3 scripts/pfbackup.py comparer 20261121-020002  # rules and aliases changed between that copy and the latest
python3 scripts/pfbackup.py configurer                # change the settings (asks each question)
python3 scripts/pfbackup.py planifier                 # write the cron line, with the schedule from the settings
python3 scripts/pfbackup.py une-fois 23:30            # one backup later, through at
python3 scripts/pfbackup.py retirer                   # remove the cron line
```

`--source-fichier <file>` reads a local `config.xml` instead of connecting to `fw01`, for tests. `--silencieux` writes only to the log; the cron line uses it. `sauvegarder` and `verifier` exit with code 1 on a failure.

## State on December 7, 2026

The cron job has run every night since November 19, with no error in the log. There are five copies, from November 18 to November 28, and `verifier` finds all five intact. The runs since November 28 found no change.

## Restoring a Copy

This procedure hasn't been tested on `fw01` yet.

1. Copy the chosen backup to your PC, for example `scp ctrl-iac:/root/sauvegardes-pfsense/config-20261128-020002.xml .`
2. In pfSense, open **Diagnostics > Backup & Restore**, choose the file under **Restore Backup** with the area **All**, then **Restore Configuration**. The firewall restarts.
3. Delete the copy from your PC.

## Limits

- The copies exist only on `ctrl-iac`, which isn't backed up ([Veeam guide](veeam-backups.md)): losing LXC 110 loses them too.
- A failed backup only shows in the log; nobody is alerted.
