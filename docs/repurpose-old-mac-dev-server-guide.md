# Repurpose an Old Mac After an Upgrade

Last reviewed: 2026-08-18

When a new Mac replaces an older MacBook, the old machine can become a quiet, low-cost home server instead of sitting in a drawer. This guide pairs the two computers:

- **Development Mac:** daily coding and, on Apple silicon, optional local AI with MTPLX, Qwen3.8, OpenCode, OMP (Oh My Pi), and optional Hermes.
- **Server Mac:** the older machine stays plugged in and runs nginx plus Cloudflare Tunnel, with optional containerized Hermes.
- **Phone:** private administration of either Mac through Tailscale, with optional Codex control through ChatGPT Remote.

The server Mac does not need to run local models. It is well suited to static sites, demos, personal tools, lightweight applications, scheduled jobs, and private administration. It is still consumer hardware on a home connection: anything it hosts depends on that Mac remaining powered, awake, booted, and online.

The local-AI and Hermes sections are optional. Skip them if the goal is only an old-Mac deployment server.

The hosting architecture is reusable across Mac generations. The MTPLX model recommendation is a dated example for an Apple-silicon development Mac with roughly 48 GB of unified memory; use the current tuner and model catalog for different hardware.

## 1. Human prerequisites and setup checklist

An agent can execute most of this guide, but the human should review this section first. The agent should walk through the checklist, explain any missing item, and pause for interactive sign-ins or consequential DNS choices. The human should enter passwords, MFA codes, payment details, recovery keys, and account tokens directly; never paste them into an agent chat or commit them to Git.

### Required accounts and access

- [ ] **Local administrator access to both Macs.** Know each account password and short login name. Run `whoami` on each Mac to confirm the short name.
- [ ] **Apple access for app installation.** The Macs and phone must be able to install the required apps; they do not need to share one Apple Account.
- [ ] **Tailscale account.** Both Macs and the phone will join the same tailnet. Enable MFA on the identity provider used to sign in.
- [ ] **Cloudflare account.** The free plan is sufficient for DNS, a locally managed Tunnel, and basic Zero Trust Access policies.
- [ ] **Domain and registrar access.** Have a domain ready and be able to edit its nameservers, DNSSEC setting, and DNS records at the registrar.
- [ ] **Git hosting account.** GitHub is used in the examples, but another Git host works. Enable MFA and prepare to authenticate its CLI interactively.
- [ ] **Coding-agent account.** ChatGPT with Codex is the primary cloud-agent example; OMP and OpenCode can also use their supported providers.

These accounts are conditional:

- [ ] **Existing Vercel account**, if a current site will stay on Vercel or be moved gradually. Keep the apex and `www` there while testing home-hosted subdomains.
- [ ] **Hermes messaging account**, only if optional phone messaging is desired. Create the Telegram bot, Discord app, or other integration later and restrict it to an explicit user allowlist.
- [ ] **Container or VM tooling**, only if Hermes will live on the old Intel Mac. The native Hermes path is for supported Apple-silicon Macs; the Intel route in this guide uses Docker or a Linux VM.

### Hardware, software, and recovery prerequisites

- [ ] **Development Mac:** Apple silicon is required for the optional MTPLX/Qwen local-model path. The example target has roughly 48 GB unified memory and macOS 14 or newer.
- [ ] **Server Mac:** the old Mac can be Intel, including a 2019 model. Install the newest macOS it reliably supports and confirm it can remain powered, ventilated, and connected by Ethernet or stable Wi-Fi.
- [ ] **Phone:** iPhone with Tailscale and Termius Starter, or Android with Tailscale and Termux/OpenSSH.
- [ ] **Backups:** make a current backup of both Macs before repurposing the old one. Keep FileVault recovery information somewhere independent of the machines.
- [ ] **Physical recovery:** retain local keyboard/display access or another trusted way to log in after a restart. Standard Tailscale on macOS may not reconnect until a user logs in.
- [ ] **Home network:** no inbound port forwarding is required. Remove or disable router forwards for SSH, HTTP, HTTPS, nginx, model APIs, and development ports.
- [ ] **Availability expectation:** accept that sites and optional agents on the old Mac stop when it sleeps, loses power, loses Internet, or is waiting at the FileVault/login screen.

### Change these macOS settings before remote installation

On the old server Mac, first create a standard macOS account named `deploy`, or choose another restricted account and replace `deploy` consistently throughout the guide. Then repeat the sharing and firewall checks on **both** Macs. Settings labels can vary slightly by macOS release.

- [ ] Open **System Settings → General → Sharing → Remote Login** and turn it on.
- [ ] Open the **Remote Login** details, choose **Only these users**, and allow only the intended account. Use the normal owner account on the development Mac and the restricted `deploy` account on the server Mac. Add a separate administrator only if it is needed for recovery.
- [ ] Leave **Allow full disk access for remote users** off unless a specific, understood task needs it.
- [ ] Open **System Settings → Network → Firewall** and turn the firewall on. Remote Login should remain reachable through Tailscale.
- [ ] Install Tailscale on both Macs, sign them into the same tailnet, rename them `dev-mac` and `deploymac`, and confirm MagicDNS is enabled in the Tailscale admin console.
- [ ] Do not enable router port forwarding and do not expose macOS Remote Login directly to the public Internet.

On the **old server Mac**:

- [ ] In **System Settings → Displays/Lock Screen/Energy Saver/Battery**, prevent system sleep while connected to power. The display may turn off; the computer must stay awake.
- [ ] Enable **Wake for network access** and **Start up automatically after a power failure** when that Mac exposes those controls.
- [ ] Keep it connected to power, use a healthy charger, provide ventilation, and consider Ethernet, a battery charge limit, and a UPS.
- [ ] Add Tailscale to login items, then perform a real reboot-and-login test before relying on remote access.

On the **development Mac**:

- [ ] Keep the Mac awake when Codex Remote, local models, or remote SSH access must remain available.
- [ ] Install the ChatGPT desktop app and enable **Settings → Connections → Control this Mac or PC** only if Codex control from the ChatGPT phone app is wanted.
- [ ] Keep MTPLX and every local model or agent API bound to `127.0.0.1`; private access to the Mac itself goes through Tailscale.

On the **phone**:

- [ ] Enable a strong device passcode and biometrics.
- [ ] Install Tailscale, join the same tailnet, and allow its VPN configuration.
- [ ] Choose Termius Starter on iPhone or Termux/OpenSSH on Android.
- [ ] Generate a unique phone SSH key later. Never transfer either Mac's private SSH key to the phone.
- [ ] If using ChatGPT Remote, install ChatGPT on the phone and sign into the same ChatGPT account and workspace as the development Mac.

### Collect these deployment decisions

Write these down before asking an agent to configure DNS or deploy a site:

- [ ] The real domain name and the registrar that controls it.
- [ ] The public hostname for the old Mac, such as `demo.example.com` or `tools.example.com`.
- [ ] Whether the apex domain and `www` remain on Vercel.
- [ ] A complete inventory or export of existing A, AAAA, CNAME, MX, TXT, CAA, DKIM, verification, and email records.
- [ ] Whether DNSSEC is currently enabled at the registrar. Do not change it until the DNS migration section says to.
- [ ] The two macOS short usernames and the final Tailscale device names.
- [ ] Which sites are public, which tools require Cloudflare Access, and which services must remain Tailscale-only.
- [ ] A recovery contact and rollback plan for any hostname that already serves production traffic.

Do not proceed with a nameserver change until the DNS record inventory and rollback plan exist. Account creation, macOS consent dialogs, MFA, DNSSEC changes, and nameserver changes are human checkpoints even when an agent performs the surrounding work.

### Names used in the commands

Use these placeholders consistently throughout this guide:

```text
example.com       the real domain
demo.example.com  a site hosted on the server Mac
deploymac         Tailscale/MagicDNS name and SSH alias for the server Mac
dev-mac           Tailscale/MagicDNS name for the development Mac
deploy            the restricted account on the server Mac
dev-user          the development Mac owner's short macOS login name
```

## Choose a path

- **Old-Mac web server only:** sections 1, 2, and 7–15.
- **Add local AI on the development Mac:** sections 3–5.
- **Add an optional always-available Hermes agent:** section 6.
- **Let an agent operate or deploy the stack:** section 13 and the included skills.

## Architecture

```text
Private management plane — Tailscale tailnet
├── development Mac — `dev-mac`
│   ├── Codex with OpenAI models
│   ├── MTPLX serving Qwen3.8-27B locally
│   ├── OpenCode and OMP using the MTPLX endpoint
│   ├── optional Hermes using the same OpenAI-compatible local endpoint
│   └── rsync/SSH deployments to `deploymac`
├── old server Mac — `deploymac`, optionally hosting a Hermes container or VM
└── phone — securely reaches either Mac from Wi-Fi or cellular

Public serving plane — Cloudflare
Internet visitors
└── Cloudflare DNS + HTTPS
    └── outbound Cloudflare Tunnel
        └── server Mac
            ├── cloudflared
            ├── nginx on 127.0.0.1:8080
            ├── static releases
            └── optional apps on other loopback ports
```

These planes have different jobs:

| Need | Route |
|---|---|
| Publish a website | Internet → Cloudflare → tunnel → nginx on the server Mac |
| Deploy or administer privately | development Mac or phone → Tailscale → server Mac |
| Reach the development Mac privately | Phone or server Mac → Tailscale → development Mac |
| Steer Codex from a phone | ChatGPT Remote → Codex host on the development Mac |

Cloudflare Tunnel and Tailscale both work without router port forwarding. Keep ports 22, 80, 443, 3000, 8000, and 8080 closed at the router. Do not make SSH or a local model API public.

## 2. Bootstrap the development Mac

Install Apple's command-line tools, Homebrew, and common development utilities:

```bash
xcode-select --install

/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

eval "$(/opt/homebrew/bin/brew shellenv)"
brew update
brew install git gh jq ripgrep fd tmux node bun rsync
```

Authenticate GitHub without copying tokens into config files:

```bash
gh auth login
gh auth status
```

### Install the coding agents

Install Codex CLI and sign in through ChatGPT:

```bash
npm install -g @openai/codex
codex login
codex login status
```

Install OpenCode and OMP:

```bash
brew install anomalyco/tap/opencode
brew install can1357/tap/omp

opencode --version
omp --version
```

OpenCode can connect to OpenAI from `/connect`. Choose **OpenAI**, then **ChatGPT Plus/Pro** if that is the account you want to use.

OMP can use Codex subscription models as well as local models. Start `omp`, run `/login openai-codex`, and finish the browser login. Use its model picker to switch between cloud and local models.

Use Codex as the primary OpenAI-backed development agent:

```bash
codex
```

Use OMP or OpenCode for the local Qwen lane. MTPLX exposes Chat Completions and Anthropic-compatible APIs, while current Codex custom providers require the Responses API. Do not insert an untested protocol shim merely to make Codex itself call the local model. Codex remains the safer reviewer for large refactors, infrastructure, authentication, and migrations.

## 3. Install MTPLX and Qwen3.8

The easiest installation is the native MTPLX Mac app. Download the DMG from [mtplx.com](https://mtplx.com), move it to Applications, and let onboarding inspect the Mac, install its engine, recommend the correct model, and tune the speculative-decoding depth.

The command-line installation is:

```bash
brew install youssofal/mtplx/mtplx
mtplx doctor
```

For a development Mac with about 48 GB of unified memory, this is a practical starting point:

| Model | Download | Use |
|---|---:|---|
| `Youssofal/Qwen3.8-27B-MTPLX-Optimized-Speed` | About 21.3 GB | Daily coding model. Dynamic 4-bit with quality-sensitive tensors retained at 8-bit. |
| Qwen3.8-27B MTPLX Optimized Quality | Larger | Optional final-pass model after testing memory pressure and speed. |

Run MTPLX auto-tuning on the actual machine. Model speed, speculative-decoding depth, and usable context vary with the chip, memory pressure, thermals, and other open applications.

In the app, select **Qwen 3.8 27B Optimized Speed**, download it, run auto-tuning, and start the server. The CLI equivalents are:

```bash
mtplx pull Youssofal/Qwen3.8-27B-MTPLX-Optimized-Speed
mtplx inspect Youssofal/Qwen3.8-27B-MTPLX-Optimized-Speed
mtplx tune --model Youssofal/Qwen3.8-27B-MTPLX-Optimized-Speed --retune
mtplx start
```

MTPLX normally serves on `127.0.0.1:8000`. It provides `/v1/chat/completions`, `/v1/completions`, `/v1/models`, an Anthropic-compatible `/v1/messages`, `/health`, and `/metrics`.

Verify the server before configuring an agent:

```bash
curl -fsS http://127.0.0.1:8000/health | jq
curl -fsS http://127.0.0.1:8000/v1/models | jq
```

For optional Hermes and other long agent sessions, configure a 65,536-token server context in the MTPLX app or the current CLI server settings, then verify the effective context. MTPLX Sustained mode is the everyday long-context path. Do not guess a CLI flag: use `mtplx start --help` or the app version installed on that Mac because the interface is actively evolving.

Keep only one large chat model loaded while testing. If Activity Monitor shows yellow/red memory pressure, reduce context or close other heavy applications before reducing model quality.

## 4. Point OpenCode and OMP at MTPLX

The MTPLX app can launch supported agents against its running server. For a reproducible manual setup, configure the endpoint explicitly.

Add this provider to `~/.omp/agent/models.yml`:

```yaml
providers:
  mtplx:
    baseUrl: http://127.0.0.1:8000/v1
    api: openai-completions
    auth: none
    compat:
      supportsDeveloperRole: false
      supportsUsageInStreaming: true
      maxTokensField: max_tokens
    models:
      - id: mtplx
        name: Qwen3.8 27B MTPLX Optimized Speed
        reasoning: true
        contextWindow: 65536
        maxTokens: 16384
```

Use the exact model ID returned by `/v1/models` if it differs from `mtplx`. Validate and start OMP:

```bash
omp models find mtplx
omp --model mtplx/mtplx
```

Merge this into `~/.config/opencode/opencode.json`:

```json
{
  "$schema": "https://opencode.ai/config.json",
  "provider": {
    "mtplx": {
      "npm": "@ai-sdk/openai-compatible",
      "name": "MTPLX (local)",
      "options": {
        "baseURL": "http://127.0.0.1:8000/v1"
      },
      "models": {
        "mtplx": {
          "name": "Qwen3.8 27B MTPLX Optimized Speed"
        }
      }
    }
  }
}
```

Run OpenCode, open `/models`, and select `mtplx/mtplx`. If `/v1/models` reports another ID, use that exact ID in both configurations.

## 5. Keep Codex and the local lane complementary

Use Codex normally for OpenAI-backed work:

```bash
codex
```

Use OMP or OpenCode for Qwen3.8 through MTPLX. OMP can also authenticate to OpenAI Codex, so one OMP installation can switch between the local MTPLX model and Codex subscription models. This provides both lanes without pretending that Chat Completions and Responses are interchangeable.

## 6. Optional: add Hermes for an always-available personal agent

Hermes is optional. Codex, MTPLX, OMP, OpenCode, Tailscale, and the deployment workflow do not depend on it.

Hermes is useful when you want something different from an interactive coding session:

- A phone-first agent through Telegram, Discord, Slack, WhatsApp, or another supported messaging gateway.
- Persistent memory and reusable skills that carry procedures across sessions.
- Scheduled agent jobs for health summaries, deployment checks, reports, reminders, and notifications.
- Webhooks and messaging delivery for event-driven automation.
- A long-running gateway that can remain available when the development Mac is elsewhere or asleep.
- Tool isolation in a container instead of granting an agent the whole macOS host by default.

It is not required merely to run a local model, and it is not a replacement for Codex as the primary repository-development agent.

Choose one placement:

| Placement | Best for | Limitation |
|---|---|---|
| Native on the development Mac | Direct use of the local MTPLX endpoint | Hermes stops when the development Mac sleeps or leaves the network |
| Docker on the server Mac | Easiest always-on messaging, memory, and scheduled jobs | Docker Desktop starts after macOS user login |
| Linux VM on the server Mac | Better isolation and a normal Linux/Docker environment | The VM must be configured to start automatically and still depends on the Mac |

Current Hermes documentation does not treat native Intel macOS as a supported installation target. On an Intel server Mac, use the official Linux container inside Docker Desktop or a Linux VM rather than installing Hermes directly into macOS. The current official image publishes both `linux/amd64` and `linux/arm64` builds.

### Option A — native Hermes on the development Mac with MTPLX

Use this option when the point of Hermes is to use Qwen3.8 through the local MTPLX server.

```bash
curl -fsSL https://hermes-agent.nousresearch.com/install.sh | bash
source ~/.zshrc
hermes model
```

In the model wizard choose:

```text
Provider:       Custom endpoint
API base URL:   http://127.0.0.1:8000/v1
API key:        no-key-required
Model:          mtplx (or the exact ID returned by /v1/models)
Context length: 65536
```

The equivalent `~/.hermes/config.yaml` section is:

```yaml
model:
  default: mtplx
  provider: custom
  base_url: http://127.0.0.1:8000/v1
  context_length: 65536
```

Use the wizard when possible because it persists provider details and validates the endpoint. Test a plain chat before adding tools, messaging, or broad terminal permissions.

Optional phone access can use the messaging gateway:

```bash
hermes gateway setup
hermes gateway

# After the foreground test works
hermes gateway install
hermes gateway start
hermes gateway status
```

Use an explicit user allowlist. Never enable an allow-all mode for an agent that can run terminal commands.

### Option B — official Hermes container on the server Mac

This is the simplest always-on Hermes placement. Complete the Tailscale and old-Mac preparation sections of this guide first.

1. Check that the server Mac is running a Docker-supported macOS release. Docker Desktop supports the current and two previous major macOS releases.
2. Install the current Docker Desktop build matching the server Mac's architecture from [Docker Desktop for Mac](https://docs.docker.com/desktop/setup/install/mac-install/).
3. Open Docker Desktop once, finish its setup, and enable **Start Docker Desktop when you sign in**.
4. Verify it before creating the agent:

```bash
docker version
docker compose version
```

Create a dedicated service directory:

```bash
mkdir -p ~/services/hermes/data
chmod 700 ~/services/hermes ~/services/hermes/data
cd ~/services/hermes
```

Create `~/services/hermes/compose.yaml`:

```yaml
services:
  hermes:
    image: nousresearch/hermes-agent:latest
    container_name: hermes
    restart: unless-stopped
    command: ["gateway", "run"]
    volumes:
      - ./data:/opt/data
    deploy:
      resources:
        limits:
          memory: 4G
          cpus: "2.0"
```

No port is published. Telegram, Discord, and similar gateways initiate outbound connections and do not need a router port or Cloudflare hostname.

Run the setup wizard inside a one-time container:

```bash
cd ~/services/hermes
docker compose pull
docker compose run --rm hermes setup
docker compose run --rm hermes gateway setup
```

For a genuinely always-available instance, configure a cloud model provider or Nous Portal here. That lets the old Mac's Hermes gateway keep working while the development Mac and MTPLX are off. Choose an allowlisted messaging account during gateway setup.

Start and verify it:

```bash
docker compose up -d
docker compose ps
docker compose logs --tail 100 hermes
```

Routine maintenance is:

```bash
cd ~/services/hermes
docker compose pull
docker compose up -d
docker compose logs --tail 100 hermes
```

The persistent configuration, secrets, memory, sessions, and skills live under `~/services/hermes/data`. Keep that directory out of Git, restrict its permissions, and include it only in an encrypted backup.

Do not mount the Docker socket, `/`, or the entire home directory into the Hermes container. Add only narrow working-directory mounts if a specific automation needs them. Do not add an `8642` or `9119` port mapping merely for convenience.

If the API or dashboard is later required, bind it to `127.0.0.1`, enable its authentication key, and reach it with an SSH port-forward over Tailscale. Never put an unauthenticated Hermes dashboard or API behind a public hostname.

Docker Desktop is a logged-in-user application on macOS. `restart: unless-stopped` restarts Hermes after Docker starts; it does not make Docker available before macOS login.

### Option C — Linux VM on the server Mac

Use a small Ubuntu Server VM when stronger separation or a conventional Linux service environment is worth the extra moving part.

1. Create the VM in UTM, VMware Fusion, or another trusted hypervisor.
2. Start with 2 virtual CPUs, 4 GB RAM, and at least 20 GB disk. Increase memory only if browser automation needs it.
3. Install the Ubuntu Server architecture matching the Mac: `amd64` for Intel or `arm64` for Apple silicon.
4. Install OpenSSH, then install Docker Engine and the Compose plugin using [Docker's official Ubuntu instructions](https://docs.docker.com/engine/install/ubuntu/).

```bash
sudo apt update
sudo apt install -y openssh-server ca-certificates curl
sudo systemctl enable --now ssh

# After installing Docker Engine and the Compose plugin from Docker's repository
sudo systemctl enable --now docker
sudo usermod -aG docker "$USER"
```

Log out of the VM and back in so group membership takes effect, then verify:

```bash
docker version
docker compose version
```

5. Install Tailscale inside the VM, join the same tailnet, and name it `hermes-vm`:

```bash
curl -fsSL https://tailscale.com/install.sh | sh
sudo tailscale up --hostname=hermes-vm
tailscale status
```

The development Mac and phone can now SSH to `hermes-vm` without exposing port 22.

6. Copy the same `compose.yaml` above into `~/services/hermes` inside the VM and run the same setup and start commands.
7. Configure the hypervisor to start this VM automatically after the server Mac logs in, then test a complete reboot.

The Linux Docker service can start Hermes automatically inside the guest, but a VM does not bypass a FileVault unlock or a hypervisor that waits for macOS login.

### Model placement rule for the old-Mac Hermes instance

The recommended server-Mac placement uses a cloud provider so the gateway is independent of the development Mac. Keep MTPLX bound to `127.0.0.1` on the development Mac.

If the server-hosted Hermes instance must use MTPLX, route it through an authenticated SSH forward over Tailscale and accept that Hermes loses model access whenever the development Mac sleeps or MTPLX stops. Do not expose port 8000 on the LAN, through Cloudflare, or directly to the tailnet. For the uncomplicated local-model path, run Hermes natively on the development Mac instead.

### Copy/paste prompt for an agent to configure optional Hermes

```text
Hermes is optional. First ask me to choose one placement: native on the
development Mac for direct MTPLX access, or the official Linux container on the server Mac for an
always-on gateway. Do not install native Hermes on Intel macOS.

For the development Mac option, verify arm64 and MTPLX health, use the official
Nous Research installer, read the exact model ID from /v1/models, and keep the endpoint on
127.0.0.1. Test one plain chat before enabling tools or messaging.

For the server Mac option, verify Docker Desktop's matching architecture build and supported macOS,
then create a Compose service using nousresearch/hermes-agent:latest, a dedicated
./data:/opt/data mount, restart: unless-stopped, 2 CPUs, 4 GB RAM, and no published
ports. Configure a cloud provider so it works while the development Mac is off. Set up one
messaging platform with an explicit user allowlist. Never mount the Docker socket,
the filesystem root, or the whole home directory. Report the placement, provider,
container health, persistence path, allowlist status, and reboot limitation.
Never print or commit tokens, configuration secrets, or auth files.
```

## 7. Connect both Macs and the phone with Tailscale

Tailscale makes the two Macs and the phone behave like a private network even when they are on different Wi-Fi networks or the phone is on cellular. There is no need to remember changing home IP addresses or expose an SSH port. With MagicDNS, the development Mac can deploy to `deploymac`, the phone can administer either computer by name, and the old Mac can privately reach the development Mac when needed.

Cloudflare is still the public website path. Tailscale is the private operator path.

### Install and name the devices

1. Install Tailscale's recommended standalone macOS app on both Macs from the [official macOS download](https://tailscale.com/download/mac). Current releases require macOS 12 Monterey or newer.
2. Install Tailscale on the phone.
3. Sign all three devices into the same Tailscale account/tailnet.
4. In the Tailscale admin console, rename the computers to `dev-mac` and `deploymac`.
5. Confirm MagicDNS is enabled under **DNS** in the admin console. It is enabled by default on newly created tailnets.

From either Mac, verify the private mesh:

```bash
tailscale status
tailscale ping deploymac
tailscale ping dev-mac
```

The `100.x` Tailscale addresses also work, but device names are easier and survive changes between home, work, and mobile networks.

### Enable Remote Login (SSH) on both Macs

Repeat these steps locally on the development Mac and the server Mac:

1. Open **Apple menu → System Settings → General → Sharing**.
2. Click the **Info** button beside **Remote Login**.
3. Turn **Remote Login** on.
4. Under **Allow access for**, choose **Only these users**.
5. Add the normal development account on `dev-mac`; add only the `deploy` account, plus a separate administrator if needed for recovery, on `deploymac`.
6. Leave **Allow full disk access for remote users** off unless a known task requires it.
7. Note the login name shown in the SSH command on that screen, then confirm it in Terminal with `whoami`.

The command-line switch is available when setting up a Mac locally:

```bash
sudo systemsetup -setremotelogin on
sudo systemsetup -getremotelogin
```

If macOS blocks `systemsetup`, use the System Settings path above. Always revisit the Remote Login details and select **Only these users**; the command merely turns the service on. This uses normal macOS SSH over Tailscale and does not publish port 22 to the Internet.

Create an Ed25519 key on the development Mac if it does not already have one:

```bash
install -d -m 700 ~/.ssh
test -f ~/.ssh/id_ed25519 || ssh-keygen -t ed25519 -a 64 -f ~/.ssh/id_ed25519
cat ~/.ssh/id_ed25519.pub
```

Copy the one-line public key printed by the last command. On the old Mac, while logged in as `deploy`, prepare the target file and open it:

```bash
install -d -m 700 ~/.ssh
touch ~/.ssh/authorized_keys
chmod 600 ~/.ssh/authorized_keys
nano ~/.ssh/authorized_keys
```

Paste the public key as its own line, save with **Control-O**, press **Return**, and exit with **Control-X**. Never copy the private key off the development Mac. On the first connection, compare the SSH host fingerprint with the one shown locally on the target Mac before accepting it.

Add this to `~/.ssh/config` on the development Mac:

```sshconfig
Host deploymac
  HostName deploymac
  User deploy
  IdentityFile ~/.ssh/id_ed25519
  IdentitiesOnly yes
```

Then test the exact path used by deployments:

```bash
nc -vz deploymac 22
ssh deploymac 'hostname; whoami'
ssh deploymac 'rsync --version | head -n 1'
```

The deployment commands later in this guide use this Tailscale-backed `deploymac` alias. They work from home, a hotel, or another network without changing the SSH configuration.

Test the reverse direction too, substituting the development Mac account name:

```bash
ssh dev-user@dev-mac 'hostname; whoami'
```

### Use either computer from the phone

SSH over Tailscale provides private terminal access to the always-on server Mac and, while it is awake, the development Mac. It uses ordinary macOS Remote Login on port 22 carried over the tailnet; it does **not** require router port forwarding or the separate Tailscale SSH server feature.

Before enrolling a phone:

1. Confirm Remote Login and key authentication work from one Mac to the other.
2. Install Tailscale on the phone, sign in to the same tailnet, accept the VPN configuration, and confirm its status is **Connected**.
3. Give the phone its own Ed25519 key. Never copy a Mac's private key onto the phone.
4. On each target Mac, record its SSH host-key fingerprint so the first phone connection can be verified:

   ```bash
   ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub
   ```

5. Add only the phone's public key as a new line in the allowed account's `~/.ssh/authorized_keys`. Repeat this for the `deploy` account on the server Mac and the normal login account on the development Mac:

   ```bash
   install -d -m 700 ~/.ssh
   nano ~/.ssh/authorized_keys
   chmod 600 ~/.ssh/authorized_keys
   ```

#### iPhone: Termius over Tailscale

Termius Starter currently includes the SSH features needed here without a paid plan.

1. Install the official Tailscale iOS app, sign in, and connect it to the tailnet.
2. Install Termius from the App Store.
3. In Termius, open **Keychain**, add a key, and choose **Generate Key**. Select Ed25519, name it `iphone-tailnet`, and protect it with a strong passphrase and Face ID when offered. Menu labels can vary slightly by release.
4. Copy or export **only the public key** and add it to both Macs using the preceding `authorized_keys` steps. Do not email, AirDrop, or otherwise export the private key.
5. Add these two hosts in Termius:

   ```text
   Alias: server Mac
   Address: deploymac
   Port: 22
   Username: deploy
   Key: iphone-tailnet

   Alias: development Mac
   Address: dev-mac
   Port: 22
   Username: the development Mac login name
   Key: iphone-tailnet
   ```

6. Connect Tailscale before opening either Termius host. On the first connection, compare the presented host fingerprint with the value recorded directly on that Mac. Do not accept an unexpected key.
7. Confirm the destination before doing any work:

   ```bash
   hostname
   whoami
   uptime
   ```

Do not save the Mac account password in Termius. The key is enough once public-key authentication works.

#### Android: Termux and OpenSSH over Tailscale

1. Install the official Tailscale Android app, sign in, accept the VPN configuration, and confirm it is connected.
2. Install Termux from F-Droid or the project's official GitHub release. The Termux maintainers describe the Google Play build as experimental; do not mix Termux and plugin packages from different sources.
3. In Termux, install OpenSSH and create a phone-specific key:

   ```bash
   pkg update
   pkg upgrade
   pkg install openssh nano
   install -d -m 700 ~/.ssh
   ssh-keygen -t ed25519 -a 64 -f ~/.ssh/id_ed25519_tailnet
   cat ~/.ssh/id_ed25519_tailnet.pub
   ```

4. Copy the single public-key line printed by the last command into `~/.ssh/authorized_keys` on both Macs. Never copy `~/.ssh/id_ed25519_tailnet` off the phone; that file is the private key.
5. Create `~/.ssh/config` in Termux:

   ```sshconfig
   Host deploymac
     HostName deploymac
     User deploy
     Port 22
     IdentityFile ~/.ssh/id_ed25519_tailnet
     IdentitiesOnly yes

   Host dev-mac
     HostName dev-mac
     User dev-user
     Port 22
     IdentityFile ~/.ssh/id_ed25519_tailnet
     IdentitiesOnly yes
   ```

   Replace `dev-user` with the development Mac's actual login name, then protect the file:

   ```bash
   chmod 600 ~/.ssh/config
   ```

6. With Tailscale connected, open each host and compare its first-connection fingerprint with the fingerprint recorded locally:

   ```bash
   ssh deploymac
   ssh dev-mac
   ```

For either phone, test both Macs while physically nearby, then disable Wi-Fi and repeat the test over cellular. If a short MagicDNS name does not resolve, confirm MagicDNS is enabled and try the full `device-name.tailnet-name.ts.net` name shown in the Tailscale admin console. A Tailscale `100.x.y.z` address also works, but the name is easier to maintain.

Use a terminal multiplexer so agent, build, and log sessions survive a mobile network change or app suspension:

```bash
tmux new -As phone
```

If the phone is lost, remove it from the Tailscale admin console and delete that phone's public-key line from `authorized_keys` on both Macs. Other devices' keys remain valid.

For full Codex control on the development Mac, use ChatGPT **Remote**, not a public Cloudflare tunnel to Codex:

1. Install the latest ChatGPT desktop app on the development Mac and sign in.
2. Open **Settings → Connections → Control this Mac or PC → Set up/Add**.
3. In the ChatGPT iOS or Android app, open **Remote** and scan the QR code.
4. Use the same ChatGPT account and workspace on both devices.
5. Keep the development Mac awake, online, powered, and running the desktop app.

Remote uses the host Mac's projects, files, credentials, permissions, plugins, and local tools. Configure and test MTPLX, OMP, and OpenCode on the Mac first. Use Remote to steer Codex on that host; use Tailscale SSH when direct terminal control of Codex, OMP, OpenCode, or the deployment server is needed.

A MacBook normally needs its lid open while acting as a Remote host. With the lid closed it also needs power and an external display. Selecting Sleep stops Remote.

Do not publish Codex app-server, SSH, MTPLX, Hermes, or any unauthenticated model endpoint through a public Cloudflare hostname. Tailscale is the access boundary for private terminal services.

### Important macOS unattended limitation

The normal Tailscale macOS app does not currently operate as a pre-login system service. After the server Mac reboots, a user generally must log in before that Mac reappears on the tailnet. FileVault can require a local unlock before macOS and any services finish starting after a cold boot. Once macOS has booted, nginx and a system-installed Cloudflare connector can start without a GUI login, but private Tailscale administration may still wait for login.

Plan for this instead of discovering it during an outage:

- Keep the old Mac plugged into reliable power and prevent system sleep.
- Enable **Start up automatically after a power failure** if that model exposes the setting.
- Add Tailscale to login items and verify it reconnects after a test reboot and login.
- Use a UPS if the hosted sites matter.
- Keep a trusted local recovery path; do not weaken the Mac with automatic login merely to avoid this limitation.
- Treat the open-source command-line `tailscaled` variant as an advanced alternative, not the default setup.

## 8. Prepare the server Mac as the deploy host

Confirm the architecture and macOS version:

```bash
uname -m
sw_vers -productVersion
```

`x86_64` is Intel and normally uses Homebrew under `/usr/local`; `arm64` is Apple silicon and normally uses `/opt/homebrew`. The website data below uses `/Users/Shared/selfhosted`, so deployments do not depend on either Homebrew prefix.

Install the base software:

```bash
xcode-select --install

/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

if [[ -x /opt/homebrew/bin/brew ]]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
else
  eval "$(/usr/local/bin/brew shellenv)"
fi

brew update
brew install nginx cloudflared git rsync jq
```

Use a dedicated standard account named `deploy` if practical. Create the release root and allow that account to manage only its deployed files:

```bash
sudo mkdir -p /Users/Shared/selfhosted/{apps/demo/releases,logs/nginx,run}
sudo chown -R deploy:staff /Users/Shared/selfhosted
chmod -R u+rwX,go+rX /Users/Shared/selfhosted
```

In macOS power settings, enable **Prevent automatic sleeping on power adapter when the display is off** and **Wake for network access** where available. A laptop used this way should remain plugged in, ventilated, and preferably use a battery charge limit. Test a display-off period and a reboot before depending on it remotely.

The public site is offline whenever this Mac sleeps, loses power, loses Internet, or its connector stops. Tailscale makes management convenient from anywhere; it does not turn consumer hardware and a home connection into a high-availability service.

## 9. Move or add the domain to Cloudflare DNS

For a new domain, using Cloudflare as the authoritative DNS provider is the easiest layout.

For an existing Vercel domain:

1. Inventory all current records first: A, AAAA, CNAME, MX, TXT, CAA, DKIM, verification, and email records.
2. Add the zone to Cloudflare and reproduce every required record.
3. If DNSSEC is enabled at the registrar, disable it before changing nameservers.
4. Change the registrar's nameservers to the pair assigned by Cloudflare.
5. Wait for Cloudflare to mark the zone **Active**.
6. Re-enable DNSSEC through Cloudflare.

The safest coexistence plan is:

```text
example.com       → Vercel production
www.example.com   → Vercel production
demo.example.com  → server Mac Cloudflare Tunnel
tools.example.com → server Mac Cloudflare Tunnel
```

When Cloudflare is authoritative DNS, use `vercel domains inspect` to get the exact records for the Vercel hostnames:

```bash
vercel domains inspect example.com
vercel domains inspect www.example.com
```

Enter those records in Cloudflare as **DNS only** (gray cloud). Tunnel hostnames remain **Proxied** (orange cloud). Do not place Cloudflare's reverse proxy in front of Vercel unless there is a deliberate, tested reason.

A hostname cannot point to both Vercel and the old Mac simultaneously. Use separate subdomains or perform an intentional DNS cutover.

## 10. Configure nginx on the server Mac

Resolve Homebrew's prefix, back up the existing configuration, and create the server directory:

```bash
BREW_PREFIX="$(brew --prefix)"
sudo cp "$BREW_PREFIX/etc/nginx/nginx.conf" "$BREW_PREFIX/etc/nginx/nginx.conf.before-selfhosted"
sudo mkdir -p "$BREW_PREFIX/etc/nginx/servers"
```

Replace `$BREW_PREFIX/etc/nginx/nginx.conf` with this minimal configuration. Replace `deploy` if the service account has another name.

```nginx
user deploy staff;
worker_processes auto;
pid /Users/Shared/selfhosted/run/nginx.pid;
error_log /Users/Shared/selfhosted/logs/nginx/error.log;

events {
    worker_connections 1024;
}

http {
    include mime.types;
    default_type application/octet-stream;
    sendfile on;
    keepalive_timeout 65;
    server_tokens off;

    access_log /Users/Shared/selfhosted/logs/nginx/access.log;
    include servers/*.conf;
}
```

Create `$BREW_PREFIX/etc/nginx/servers/deploy.conf`:

```nginx
server {
    listen 127.0.0.1:8080 default_server;
    server_name _;
    return 404;
}

server {
    listen 127.0.0.1:8080;
    server_name demo.example.com;

    root /Users/Shared/selfhosted/apps/demo/current;
    index index.html;

    location / {
        try_files $uri $uri/ =404;
    }
}
```

For a single-page app with client-side routing, change the last line to:

```nginx
try_files $uri $uri/ /index.html;
```

Validate and install nginx as a boot-level service:

```bash
NGINX_BIN="$(brew --prefix)/bin/nginx"
BREW_BIN="$(command -v brew)"
sudo "$NGINX_BIN" -t
sudo "$BREW_BIN" services start nginx
sudo "$BREW_BIN" services list
curl -I -H 'Host: demo.example.com' http://127.0.0.1:8080/
```

The first curl returns 404 until the first release exists; that is expected.

### Optional dynamic app

Run each app on its own loopback port under launchd, then proxy it through nginx:

```nginx
server {
    listen 127.0.0.1:8080;
    server_name app.example.com;

    location / {
        proxy_pass http://127.0.0.1:3000;
        proxy_http_version 1.1;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $http_cf_connecting_ip;
        proxy_set_header X-Forwarded-For $http_cf_connecting_ip;
        proxy_set_header X-Forwarded-Proto https;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "upgrade";
    }
}
```

Do not use the static release script below for an app with a database, server-side state, or migrations. Give those services a dedicated deploy and rollback procedure.

## 11. Create the Cloudflare Tunnel

Use a **remotely managed** tunnel unless configuration-as-code is specifically required.

1. In Cloudflare, open **Networking/Zero Trust → Tunnels**.
2. Create a tunnel such as `mac-deploy-01`.
3. Choose the macOS connector instructions.
4. Copy the generated service-install command and run it locally on the old Mac.

It will resemble:

```bash
sudo cloudflared service install '<TUNNEL_TOKEN>'
```

The token is a secret. Do not put it in shell history shared with others, Git, a Codex prompt, a screenshot, or this guide.

Add a published application route:

```text
Public hostname: demo.example.com
Service:         http://127.0.0.1:8080
```

Cloudflare creates the proxied DNS record for a dashboard-managed route. Add another published hostname for each nginx site or app. One tunnel can serve several hostnames.

Check the connector:

```bash
sudo launchctl print system/com.cloudflare.cloudflared
sudo tail -n 100 /Library/Logs/com.cloudflare.cloudflared.err.log
sudo tail -n 100 /Library/Logs/com.cloudflare.cloudflared.out.log
```

For private dashboards or admin tools, add a Cloudflare Access policy with email one-time PIN, GitHub, Google, or another identity provider. A random hostname is not access control.

## 12. Deploy static sites with versioned releases

Build on the development Mac and copy only the finished bundle. Require an `index.html`, exclude `.env`, credentials, source secrets, logs, and unrelated files.

This repository includes a reusable deployment skill and checked helper script. Validate a new target without connecting first:

```bash
skills/deploymaclab/scripts/deploy-static-release.sh \
  --source dist \
  --slug demo \
  --hostname demo.example.com \
  --dry-run
```

Remove `--dry-run` only after reviewing the resolved source, host, URL, and release path. The equivalent manual flow is shown below so the deployment is not a black box.

First deploy:

```bash
SITE=demo
RELEASE_ID="$(date +%Y%m%d-%H%M%S)"
REMOTE_ROOT="/Users/Shared/selfhosted/apps/$SITE"

test -f dist/index.html
ssh deploymac "mkdir -p '$REMOTE_ROOT/releases/$RELEASE_ID'"
rsync -az --delete dist/ "deploymac:$REMOTE_ROOT/releases/$RELEASE_ID/"
ssh deploymac "ln -s '$REMOTE_ROOT/releases/$RELEASE_ID' '$REMOTE_ROOT/current.next' && mv -h -f '$REMOTE_ROOT/current.next' '$REMOTE_ROOT/current'"
```

Verify both routing layers:

```bash
ssh deploymac "curl -fsSI -H 'Host: demo.example.com' http://127.0.0.1:8080/"
curl -fsSI https://demo.example.com/
```

For an update, keep previous release directories. Roll back by atomically pointing `current` at a known-good release and re-running both checks. Normal static updates do not need an nginx reload.

Before a new hostname goes live:

1. Add its release root.
2. Add an exact nginx server block.
3. Validate nginx with the Homebrew-installed binary.
4. Reload nginx.
5. Add the tunnel published hostname.
6. Verify origin and public HTTPS.

```bash
NGINX_BIN="$(brew --prefix)/bin/nginx"
sudo "$NGINX_BIN" -t && sudo "$NGINX_BIN" -s reload
```

## 13. Run the stack from Codex or another agent harness

The repository ships three portable Agent Skills:

| Skill | Use it for |
|---|---|
| [`installmaclab`](../skills/installmaclab/SKILL.md) | Hardware and account discovery, required/optional/skipped module planning, human checkpoints, phased installation, and end-to-end verification |
| [`operatemaclab`](../skills/operatemaclab/SKILL.md) | Read-only health checks, layer-by-layer diagnosis, targeted service starts/restarts, Cloudflare connector checks, MTPLX health, and optional Hermes container operations |
| [`deploymaclab`](../skills/deploymaclab/SKILL.md) | Secret-aware static bundle validation, timestamped releases, atomic cutover, origin/public verification, and rollback preservation |

All three are ordinary `SKILL.md` packages. Their instructions rely on SSH, curl, rsync, Docker Compose, and service CLIs rather than a proprietary agent API.

### Install in Codex

From the root of this repository:

```bash
./scripts/install-skills.sh
```

Start a new Codex task so the skill catalog refreshes. Example requests:

```text
Use $installmaclab to assess both Macs and show what is required, optional, already complete, or safe to skip before changing anything.
```

```text
Use $operatemaclab to check the entire stack and report the first unhealthy layer. Do not restart anything.
```

```text
Use $deploymaclab to dry-run a deployment of ./dist as slug demo to demo.example.com through deploymac. Show the resolved target before deploying.
```

### Use with another harness

Copy or symlink each complete skill folder into that harness's documented skills directory. Preserve the folder structure, including `references/` and `scripts/`.

If a harness does not discover Agent Skills automatically, give it the skill explicitly:

```text
Read skills/installmaclab/SKILL.md and guide me through only the modules I choose.
```

```text
Read skills/operatemaclab/SKILL.md and follow it to perform a read-only stack health check.
```

```text
Read skills/deploymaclab/SKILL.md and dry-run the requested static deployment before making any remote change.
```

Supply environment-specific values in the request or repository instructions: the SSH alias, exact public hostname, source directory, app slug, and any non-default paths. Keep passwords, private keys, tunnel tokens, API keys, and secret-bearing configuration files out of skills and prompts.

The skills deliberately separate installation, ordinary operations, and deployments. Selecting a module during planning does not authorize an external account or DNS change, a request to inspect health does not authorize a restart or upgrade, and a normal static release does not authorize DNS, nginx, or Cloudflare changes.

## 14. Operations and security checklist

- Keep the development Mac's model servers on `127.0.0.1`.
- Bind nginx and apps on the server to `127.0.0.1`.
- Do not forward router ports to either Mac.
- Use SSH keys over Tailscale; disable password SSH only after key-based access and recovery are tested.
- Restrict Tailscale membership to trusted accounts, use MFA, and remove lost or retired devices promptly.
- Use Cloudflare Tunnel for public sites and Tailscale for private administration; do not blur the two access paths.
- Enable the macOS firewall.
- Keep Cloudflare Tunnel tokens and UUID credential files out of Git.
- Put private tools behind Cloudflare Access.
- Keep Git clean enough to review agent diffs before deploy.
- Use locked dependencies and run tests/linters before publication.
- Back up release content and any dynamic data separately.
- Update both Macs regularly.

Service checks on the server Mac:

```bash
NGINX_BIN="$(brew --prefix)/bin/nginx"
BREW_BIN="$(command -v brew)"
sudo "$NGINX_BIN" -t
sudo "$BREW_BIN" services list
sudo launchctl print system/com.cloudflare.cloudflared
curl -fsSI -H 'Host: demo.example.com' http://127.0.0.1:8080/
curl -fsSI https://demo.example.com/
```

Upgrade deliberately:

```bash
brew update
brew upgrade nginx cloudflared
NGINX_BIN="$(brew --prefix)/bin/nginx"
BREW_BIN="$(command -v brew)"
sudo "$NGINX_BIN" -t
sudo "$BREW_BIN" services restart nginx
```

If Cloudflare shows error 1033, the tunnel has no healthy connector. Check whether the old Mac is awake and online, then inspect the cloudflared service and logs.

## 15. Availability and Vercel tradeoff

The self-hosted route is excellent for demos, experiments, personal tools, model-backed apps, and avoiding per-deployment hosting costs. It is not equivalent to Vercel's availability.

The site needs every link in this chain:

```text
old Mac powered on and awake
→ home Internet working
→ cloudflared healthy
→ nginx healthy
→ app/content healthy
```

Keep important production sites on Vercel until there is monitoring, tested backup/restore, a UPS, and preferably a second tunnel connector/origin. It is perfectly reasonable to keep `example.com` and `www` on Vercel while using `demo`, `tools`, and `lab` subdomains on the home Mac.

## Official references

- [OpenAI Codex authentication](https://learn.chatgpt.com/docs/auth)
- [OpenAI Codex Remote connections](https://learn.chatgpt.com/docs/remote-connections)
- [OpenAI: save repeatable workflows as Agent Skills](https://learn.chatgpt.com/use-cases/reusable-codex-skills)
- [Apple: enable Remote Login for SSH/SFTP](https://support.apple.com/guide/mac-help/mchlp1066/mac)
- [Apple: `systemsetup` remote-login and power settings](https://support.apple.com/guide/remote-desktop/about-systemsetup-apd95406b8d/mac)
- [Tailscale macOS installation](https://tailscale.com/docs/install/mac)
- [Tailscale iOS installation](https://tailscale.com/docs/install/ios)
- [Tailscale Android installation](https://tailscale.com/docs/install/android)
- [Tailscale MagicDNS](https://tailscale.com/docs/features/magicdns)
- [Tailscale macOS variants](https://tailscale.com/docs/concepts/macos-variants)
- [Tailscale unattended macOS limitation](https://tailscale.com/docs/how-to/run-unattended#macos)
- [Termius for iPhone and iPad](https://apps.apple.com/us/app/termius-modern-ssh-client/id549039908)
- [Termux official site](https://termux.dev/en/)
- [Termux installation sources and package-source warning](https://github.com/termux/termux-app/blob/master/README.md)
- [MTPLX project and documentation](https://github.com/youssofal/MTPLX)
- [OpenCode providers](https://opencode.ai/docs/providers)
- [OMP providers and local-engine discovery](https://github.com/can1357/oh-my-pi/blob/main/docs/providers.md)
- [Hermes Agent quickstart](https://github.com/NousResearch/hermes-agent/blob/main/website/docs/getting-started/quickstart.md)
- [Hermes platform support](https://github.com/NousResearch/hermes-agent/blob/main/website/docs/getting-started/platform-support.md)
- [Hermes official Docker guide](https://github.com/NousResearch/hermes-agent/blob/main/website/docs/user-guide/docker.md)
- [Hermes scheduled-agent jobs](https://github.com/NousResearch/hermes-agent/blob/main/website/docs/user-guide/features/cron.md)
- [Hermes local model FAQ](https://github.com/NousResearch/hermes-agent/blob/main/website/docs/reference/faq.md)
- [Hermes custom providers](https://github.com/NousResearch/hermes-agent/blob/main/website/docs/integrations/providers.md)
- [Docker Desktop installation on Intel Mac](https://docs.docker.com/desktop/setup/install/mac-install/)
- [Docker Desktop login-start setting](https://docs.docker.com/desktop/settings-and-maintenance/settings/)
- [Docker Engine installation on Ubuntu](https://docs.docker.com/engine/install/ubuntu/)
- [Tailscale installation on Linux](https://tailscale.com/docs/install/linux)
- [Cloudflare Tunnel setup](https://developers.cloudflare.com/tunnel/setup/)
- [Cloudflare Tunnel routing](https://developers.cloudflare.com/tunnel/routing/)
- [Cloudflare Tunnel as a macOS service](https://developers.cloudflare.com/tunnel/advanced/local-management/as-a-service/macos/)
- [Cloudflare full DNS setup](https://developers.cloudflare.com/dns/zone-setups/full-setup/setup/)
- [Vercel custom domain setup](https://vercel.com/docs/domains/set-up-custom-domain)
- [Vercel with Cloudflare](https://vercel.com/kb/guide/cloudflare-with-vercel)
- [Homebrew installation](https://docs.brew.sh/Installation)
- [Homebrew support tiers](https://docs.brew.sh/Support-Tiers)
