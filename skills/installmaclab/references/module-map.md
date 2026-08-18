# Maclab module map

Use this map to construct the installation plan. “Optional” means skip it unless the human wants the outcome it provides.

## Foundation

| Module | Default | Provides | Depends on | If skipped |
|---|---|---|---|---|
| Human prerequisites and backups | Required | Safe recovery and account readiness | Local access to both Macs | Do not proceed with system or DNS changes |
| Restricted server account | Required for server use | Separates deployments from daily/admin work | Local administrator | Use an explicitly chosen equivalent account instead |
| Tailscale on both Macs | Required for private two-Mac operation | Stable private reachability and MagicDNS | Same tailnet account | Administration is local-only; do not replace it with public SSH |
| Remote Login and SSH keys | Required for remote deploy/admin | Secure terminal and rsync access | Tailscale, allowed macOS accounts | Cross-device deployment and administration are unavailable |
| Git and development tools | Required for agent-driven development | Repositories, builds, deploy tooling | Development Mac | The guide can still be followed manually on the server |

## Public hosting

| Module | Default | Provides | Depends on | If skipped |
|---|---|---|---|---|
| nginx on the old Mac | Optional | Loopback web origin and static releases | Awake server Mac | The old Mac can remain a private Tailscale host |
| Cloudflare Tunnel | Optional | Public HTTPS without router forwarding | nginx/app origin, Cloudflare account | No public home-hosted hostname |
| Cloudflare DNS migration | Optional | Authoritative DNS and tunnel routing | Domain/registrar access and record inventory | Keep current DNS provider; a compatible partial route must be designed separately |
| Vercel coexistence | Optional | Keeps apex/`www` on Vercel while testing subdomains | Existing Vercel deployment | Ignore all Vercel-specific steps |
| Static deployment skill | Optional | Versioned rsync releases and rollback | SSH, nginx, public hostname | Deploy manually or use a different platform |

## Development and agents

| Module | Default | Provides | Depends on | If skipped |
|---|---|---|---|---|
| Codex | Optional | OpenAI-backed development and host control | Supported account and development Mac | Use another harness |
| OpenCode or OMP | Optional | Alternative coding-agent interfaces | Chosen provider | Use Codex or another harness only |
| MTPLX and Qwen3.8 | Optional | Fast private local-model lane | Capable Apple-silicon development Mac | Agents use cloud providers only |
| Hermes | Optional | Persistent personal agent and messaging integrations | Supported native Mac or container/VM; chosen model/provider | Skip Docker/VM and messaging setup |

## Remote phone access

| Module | Default | Provides | Depends on | If skipped |
|---|---|---|---|---|
| Tailscale on phone | Optional | Private access from Wi-Fi or cellular | Same tailnet | Phone cannot privately reach the Macs |
| Termius on iPhone | Choose one phone path | Graphical SSH client | Tailscale, unique phone key | Use Android/Termux or no phone SSH |
| Termux on Android | Choose one phone path | OpenSSH terminal | Tailscale, unique phone key | Use iPhone/Termius or no phone SSH |
| ChatGPT Remote | Optional | Steer host-side Codex from ChatGPT mobile | ChatGPT desktop/mobile, awake development Mac | Use Tailscale SSH for terminal control |

## Dependency rules

- Public hosting does not require local AI or Hermes.
- Local AI does not require the old server Mac.
- Hermes can use a cloud provider without MTPLX, or a local endpoint on the development Mac while that Mac is online.
- Phone SSH requires Tailscale and Remote Login but does not require Cloudflare.
- Cloudflare Tunnel does not replace Tailscale; they serve public and private traffic respectively.
- A Vercel account is irrelevant unless an existing or future hostname remains on Vercel.
- When the old Mac is Intel, use it for hosting and lightweight containers; run demanding inference on the newer Apple-silicon Mac.
