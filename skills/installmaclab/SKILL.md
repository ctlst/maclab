---
name: installmaclab
description: Assess and guide installation of the modular Maclab two-Mac development and self-hosting stack. Use when a person wants to set up, resume, or plan Maclab and needs each component classified as required, optional, already complete, or skipped before changes begin.
---

# Install Maclab

Walk the human through a safe, modular installation. Do not install every component by default.

## Load the source of truth

Read the Maclab guide before acting. Resolve it in this order:

1. A path supplied by the user.
2. `docs/repurpose-old-mac-dev-server-guide.md` in the current Maclab checkout.
3. The canonical public guide at `https://github.com/ctlst/maclab/blob/main/docs/repurpose-old-mac-dev-server-guide.md`.

Read [references/module-map.md](references/module-map.md) to classify modules and dependencies. Use the detailed guide only for the selected modules; do not load or execute skipped sections.

## Start with discovery

Use read-only checks where possible before asking questions:

```bash
uname -m
sw_vers -productVersion
whoami
system_profiler SPHardwareDataType
command -v brew git gh tailscale cloudflared nginx docker mtplx codex opencode omp hermes
```

When both Macs are reachable, inspect the second one through the user-provided Tailscale/SSH name only after confirming that access is expected. Never scan the LAN or guess credentials.

Collect or confirm:

- Which Mac is the development Mac and which is the old server Mac.
- Architecture, macOS version, memory, disk space, account short names, and current backup/recovery status.
- Whether the goal includes public hosting, private remote administration, local AI, Hermes, phone access, Codex Remote, Vercel coexistence, and automated static deployments.
- Whether Cloudflare, Tailscale, Git hosting, coding-agent, domain registrar, and optional Vercel accounts already exist.
- The domain and proposed public hostname, but never account passwords, MFA codes, private keys, tunnel tokens, or recovery secrets.

## Present the module plan first

Before any installation or settings change, show a compact plan with these columns:

| Module | Status | Why | Human checkpoint |
|---|---|---|---|
| Example | Required / Optional / Already complete / Skip | Dependency or user goal | Sign-in, setting, DNS approval, or none |

Explain the practical consequence of every skipped module. Ask only for choices that materially change the plan. Do not block on details that can be discovered safely.

## Execute in checkpoints

Work one approved phase at a time:

1. Human prerequisites, backups, recovery, accounts, and module choices.
2. macOS Remote Login, firewall, sleep/power, and restricted accounts.
3. Development tools and chosen agent harnesses.
4. Optional MTPLX/Qwen local-model lane.
5. Optional Hermes placement and configuration.
6. Tailscale, MagicDNS, SSH keys, and optional phone access.
7. Optional nginx, Cloudflare Tunnel, and DNS/Vercel coexistence.
8. Optional deployment automation and end-to-end verification.

At the start of each phase, state what will change and which machine it affects. At the end, verify observable results and summarize what remains. A failure in one optional module does not justify changing or reinstalling an unrelated module.

Pause for the human to:

- Enter passwords, MFA codes, recovery information, or provider authentication.
- Approve macOS consent dialogs and change System Settings.
- Confirm a DNS inventory and rollback plan before DNSSEC or nameserver changes.
- Authorize public deployment, messaging integration, service restart, or other external mutation not already requested.

## Installation boundaries

- Do not expose SSH, MTPLX, Hermes, Codex transports, dashboards, or development ports through the router or a public tunnel.
- Keep local model and app origins on `127.0.0.1`; use Tailscale for private access.
- Do not install the optional local-model, Hermes, phone, Vercel, or public-hosting lanes when the human skips them.
- Do not promise useful native local-model performance on an old Intel Mac. Prefer the newer Apple-silicon Mac for inference.
- Do not weaken FileVault, enable automatic login, broaden Remote Login to all users, or copy private SSH keys between devices for convenience.
- Do not print, persist, or commit secrets. A redacted progress record may contain statuses and hostnames only when the human asks for one.
- Treat the old Mac's sleep, power, Internet, login, and standard macOS Tailscale limitations as availability constraints, not installation bugs.

## Finish

Run the selected end-to-end checks from the guide. Report:

- Modules installed, already present, and skipped.
- Both hostnames and the private SSH paths that were actually tested.
- Public hostnames and origin/public checks, if hosting was selected.
- Agent/local-model/Hermes health, if selected.
- Reboot, sleep, cellular-phone, and recovery tests completed or still pending.
- Exact next step and any human-owned checkpoint.
