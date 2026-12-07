# Demos

One file per team member: a full demo of their part of the project, with the explanations to give and the commands to run. A file ending in `-abr` is the abridged version of the same demo, about 5 minutes. Each full demo follows the same outline:

1. **What I built**: the tasks of the planning workbook and where each result lives.
2. **Before the demo**: tunnels, accounts and data to prepare.
3. **Demo script**: each part with what to say, what to show and the expected result.
4. **Questions to expect** and **problems solved along the way**.
5. **Limits and what's left**.

| Member | Demo | Tasks |
| ------ | ---- | ----- |
| Alexy Després | [Full (25 min)](alexy-despres.md), [short (5 min)](alexy-despres-abr.md) | Terraform (T1.3), k3s (T1.5), FreePBX telephony (T3.1), LAMP web server and website (T3.2), Netdata (T3.3), website backup script (T5.2) |
| Loucas Viens | [Full (30 min)](loucas-viens.md), [employee import script (10 min)](loucas-viens-t54.md) | Proxmox (T1.1), physical network and VLANs (T1.2), Xray VPN (T2.2), Caddy (T2.4), Active Directory (T4.1), employee import script (T5.4), \*arr suite (T7.2), AMP (T7.4), water sensor |
| Nicolas-André Anillo | *to come* | |
| Joshua Leclerc | *to come* | |

## Reaching the infrastructure from a laptop

Since November 16, 2026, the Xray VPN leads straight to the centre's VLANs (with the rights of VLAN 10) and resolves the internal names: with the VPN on (Hiddify in VPN mode, Tailscale off), open `https://<name>.divertissementestrie.ca` or `ssh dc01.cde.lan` directly, without a tunnel.

A VPN client that only carries the cégep network (Alexy's laptop, for example) still goes through `ctrl-iac`, the control station in VLAN 10, as every demo did before. One SSH tunnel opens the web interfaces published by `proxy01`, and the names have to point to it in the browser (in Firefox or Zen, `about:config`, `network.dns.localDomains`):

```bash
ssh -N -L 8443:10.10.80.10:443 ctrl-iac
```

```
www.divertissementestrie.ca,phpmyadmin.divertissementestrie.ca,freepbx.divertissementestrie.ca,pfsense.divertissementestrie.ca
```

Add any other published name to that list the same way (`proxmox`, `jellyfin`, `homarr`, `osticket`...: the full list is in the [Caddy guide](../guides/publishing-services-with-caddy.md)). Then open `https://<name>.divertissementestrie.ca:8443`. The certificates are real (Let's Encrypt), so there's no warning.
