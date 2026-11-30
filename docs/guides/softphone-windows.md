# Softphone on Windows

How to turn a team member's Windows PC into one of the centre's phones: the Xray VPN (Hiddify), the MicroSIP softphone, and the tests that prove it works. The phone system itself is described in the [FreePBX guide](freepbx.md).

| Person  | Extension | Name              |
| ------- | --------- | ----------------- |
| Loucas  | 101       | Gérance           |
| Nicolas | 102       | Accueil (shared with the reception's desk phone) |
| Joshua  | 103       | Soutien technique |
| Alexy   | 104       | Poste polyvalent  |

## How It Works

```
PC (MicroSIP) → Hiddify, VPN mode → Xray portal (184.163.50.238) → Xray bridge on pve, exits from 10.85.2.127
             → fw01's WAN address 10.85.2.16, UDP 5060 and 10000 to 20000 → voip01 (10.10.20.20)
```

fw01 forwards SIP (5060/UDP) and audio (10000 to 20000/UDP) to `voip01` only when they come from the VPN's exit, `10.85.2.127`. This has three consequences:

- The softphone's server is **`10.85.2.16`**, never `10.10.20.20` or a `divertissementestrie.ca` name. The VPN sends traffic for the centre's VLANs out of pve's VLAN 10 address, and `voip01` doesn't accept SIP from VLAN 10.
- The softphone works from anywhere (home, cégep) **as long as Hiddify is on, in VPN mode**.
- A laptop plugged into the [switch](switch.md) with Hiddify off can't register: VLAN 10 isn't allowed to reach the phone system.

Every PC on the VPN reaches `voip01` from the same address, `10.85.2.127`. `voip01`'s fail2ban blocks an address after a few failed logins, but never that one: otherwise one PC with a wrong password would cut off every softphone on the VPN. The flip side is that nothing slows down password guessing through the VPN, so keep the VPN link and the passwords private.

## Before You Start

| What | Where it comes from |
| ---- | ------------------- |
| A Windows 10 or 11 PC, with administrator rights | Hiddify needs them for VPN mode |
| A headset with a microphone | Recommended: the PC's speakers and microphone cause echo |
| The Hiddify link (`vless://…`) | The person who manages the VPN portal, privately. It holds the VPN's keys |
| Your extension's SIP password (`poste-<n>-sip`) and voicemail PIN (`poste-<n>-messagerie`) | Alexy, privately (see below) |

Never paste the Hiddify link or a password in a group chat, a commit or a screenshot.

### For the Administrator: Handing Out the Passwords

The passwords are on `ctrl-iac`, in `/root/.cde-secrets/voip01/`. For Loucas (101), for example:

```bash
ssh ctrl-iac
cat /root/.cde-secrets/voip01/poste-101-sip
cat /root/.cde-secrets/voip01/poste-101-messagerie
```

Send them to the person in a private message. A password changed later in the FreePBX web interface no longer matches the file: give the new one instead.

## 1. Hiddify (VPN)

If Hiddify is already installed and used for the demos, just check steps 3, 4 and 6.

The labels below are those of Hiddify 5.9.

1. Download the Windows installer (`Hiddify-Windows-Setup-x64.exe`) from the [Hiddify releases](https://github.com/hiddify/hiddify-app/releases) and install it.
2. Copy the `vless://…` link, then on Hiddify's **Home** page click **+** → **Clipboard**.
3. In **Settings → Inbound → Service mode**, choose **VPN**. Not "Proxy service only" or "Set system proxy": a proxy only carries web traffic, not SIP and audio.
4. **Quit Tailscale** if it's installed (right-click its icon in the taskbar → Exit): it takes over Windows' DNS and the VPN stops working.
5. Connect. The first time, Hiddify asks **Send all apps through the VPN?**: choose **Use VPN mode**, then **Yes** when Windows asks for administrator permission (only once, to install Hiddify's background service). If you chose "Use system proxy" by mistake, go back to step 3.
6. Check in PowerShell that the VPN reaches the centre:

   ```powershell
   Test-NetConnection freepbx.divertissementestrie.ca -Port 443
   ```

   `TcpTestSucceeded : True` means the VPN works. `False`, or a name that doesn't resolve, means one of these:
   - Hiddify isn't connected in VPN mode.
   - Tailscale is still running.
   - The built-in **Bypass LAN** rule (Settings → Routing) sends the `10.x` addresses outside the VPN: switch it off.

## 2. Microphone Access

Windows can block desktop apps from the microphone. In **Settings → Privacy & security → Microphone** (Windows 10: **Settings → Privacy → Microphone**), turn on:

- **Microphone access**
- **Let desktop apps access your microphone**

## 3. MicroSIP

1. Download MicroSIP from [microsip.org/downloads](https://www.microsip.org/downloads) (the installer, or the portable version) and install it.
2. Open MicroSIP. When Windows Defender Firewall asks, click **Allow access** with **both Private and Public networks** ticked: Windows usually classes Hiddify's VPN adapter as a public network, and without this, incoming calls may not ring.
3. In MicroSIP's main menu, choose **Add Account** (you can also right-click its icon in the taskbar), and fill it in, with your extension in place of `<n>`:

   | Field            | Value                                  |
   | ---------------- | -------------------------------------- |
   | SIP Server       | `10.85.2.16`                           |
   | SIP Proxy        | Empty                                  |
   | Username         | `<n>` (for example `101`)              |
   | Domain           | `10.85.2.16`                           |
   | Login            | `<n>`                                  |
   | Password         | Your `poste-<n>-sip` password          |
   | Display Name     | Your name                              |
   | Voicemail Number | `*97`                                  |
   | Media Encryption | Disabled                               |
   | Transport        | UDP                                    |
   | ICE              | Unticked                               |

   Leave the other fields (Public Address, Allow IP Rewrite, Keep-Alive…) as they are, then click **Save**.
4. After a few seconds, the status bar at the bottom shows a green icon and **Online**. If it shows an error instead, go to [Troubleshooting](#troubleshooting).
5. MicroSIP uses Windows' default speaker and microphone: make the headset the default device in Windows' sound settings, or pick it in MicroSIP's **Settings**. Leave **Audio Codecs** as they are: FreePBX accepts G.722 and G.711 (u-law and A-law).

One extension takes one device at a time (102 takes two: the reception's desk phone and Nicolas's PC). A second PC that registers on the same extension pushes the first one off.

## 4. Tests

Do them in this order: each one checks a bit more of the path.

| Test | How | Expected result |
| ---- | --- | --------------- |
| Registration | Look at the bottom of MicroSIP | **Online** |
| Audio both ways | Dial `*43` (echo test) | A French message, then you hear yourself with a short delay |
| Calling | Dial another person's extension, for example `104` | Their phone rings; you hear each other |
| Being called | Ask someone to dial your extension | MicroSIP rings |
| Ring group | Dial `600` | Every phone rings. Without an answer, the call goes to 102's voicemail after 30 seconds |
| Voicemail | Dial `*97`, then enter your `poste-<n>-messagerie` PIN | The French voicemail menu |

The administrator can also check from `voip01`:

```bash
sudo asterisk -rx "pjsip show contacts"
```

Each PC shows up as `<n>/sip:<n>@10.85.2.127:<port>`, with the status **Avail**.

## Troubleshooting

| Symptom | Likely cause and fix |
| ------- | -------------------- |
| MicroSIP shows **Request Timeout** or never gets to Online | The VPN doesn't carry the traffic: do the check of [step 1](#1-hiddify-vpn) again (VPN mode, Tailscale, Bypass LAN). Check that the SIP server and the domain are `10.85.2.16` |
| **Forbidden** or **Unauthorized** | Wrong password, or Username and Login aren't the extension number. Turn the account off before checking, so it stops trying |
| Online, but no sound, or sound in one direction only | Microphone access (step 2), or the wrong device in MicroSIP's settings. If `*43` is silent too, fw01's forwarding of 10000 to 20000/UDP is missing, or fw01's WAN address changed ([FreePBX guide](freepbx.md#softphones-on-the-pcs)) |
| The call fails right away with **Not Acceptable Here** | No codec in common. In MicroSIP's **Settings → Audio Codecs**, move G.722 or G.711 into the list on the right |
| Calls out work, but the PC never rings | The firewall prompt was refused, or only Private was ticked. In Windows Security → Firewall → **Allow an app through firewall**, tick MicroSIP for Private and Public |
| The voicemail doesn't react to the PIN | In MicroSIP's **Settings**, set **DTMF Method** to RFC2833 |
| Another person's PC keeps going offline | Two PCs use the same extension: the last one to register pushes the other off. Each person keeps their own extension |

## Status

As of November 30, 2026, nobody has followed this guide on a Windows PC yet: the first person to do it should go through the [tests](#4-tests) and report what happens. The path itself works: a test SIP client registered through the VPN, passed the echo test and rang the desk phone on November 11. The reception's desk phone is unplugged for now, so a call to `102` or `600` only rings the PCs.
