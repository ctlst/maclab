# Maclab

Maclab is a practical guide and set of portable Agent Skills for turning an older Mac into an always-on development and deployment server after upgrading to a newer Mac.

The complete setup can provide:

- Private access between both Macs and a phone through Tailscale.
- SSH administration without router port forwarding.
- nginx and Cloudflare Tunnel hosting from the older Mac.
- Versioned static deployments from the development Mac.
- Optional local AI on a capable Apple-silicon Mac using MTPLX and Qwen3.8.
- Optional Hermes on the development Mac or in a container/VM on the older Mac.
- Codex control from a phone through ChatGPT Remote, Termius, or Termux.

Every optional component can be skipped. Start with the [full setup guide](docs/repurpose-old-mac-dev-server-guide.md), or let the installer skill assess the machines and build a smaller plan.

## Repository layout

```text
docs/
  repurpose-old-mac-dev-server-guide.md  Complete human and agent guide
skills/
  installmaclab/                         Guided, modular installation
  operatemaclab/                         Health checks and service operations
  deploymaclab/                          Static release deployment and rollback
scripts/
  install-skills.sh                      Install the skills for Codex
```

## Install the Codex skills

Clone the repository and run:

```bash
git clone https://github.com/ctlst/maclab.git
cd maclab
./scripts/install-skills.sh
```

Start a new Codex task so its skill catalog refreshes. Then ask:

```text
Use $installmaclab to assess my Macs and walk me through the setup. Explain what is required, optional, or safe to skip before installing anything.
```

The friendly command name is “installmaclab.” Codex invokes skills with `$installmaclab`; another agent harness may use a slash command or a different skill syntax. If it does not discover Agent Skills automatically, point it directly at `skills/installmaclab/SKILL.md`.

## Optional menu-bar utility

[Clamshell Toggle](apps/clamshell-toggle/) is a small Mac app for switching system sleep on or off, with a downloadable universal macOS package.

## Safety model

- Tailscale is the private management network.
- Cloudflare Tunnel is the public website path.
- SSH, model APIs, Hermes, dashboards, and development ports are not exposed publicly.
- The installer pauses for passwords, MFA, macOS consent dialogs, DNSSEC, nameserver changes, and other human checkpoints.
- The old Mac must remain powered, awake, online, and past its login/FileVault screen for everything hosted on it to remain available.

## Project status

Maclab is an operational guide, not a one-command unattended installer. macOS versions, hardware generations, provider interfaces, and model runtimes change. The skills inspect the actual environment, show their plan, and use the guide as the maintained source of truth.
