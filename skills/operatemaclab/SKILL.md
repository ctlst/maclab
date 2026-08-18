---
name: operatemaclab
description: Inspect, start, restart, and troubleshoot an installed Maclab stack using Tailscale SSH, MTPLX, nginx, Cloudflare Tunnel, and optional containerized Hermes. Use for health and service operations, not initial installation or publishing a new static release.
---

# Operate Maclab

Operate the exact services the user requests while preserving the split between the development Mac and the old server Mac.

## Resolve the environment

Use values supplied by the user or repository before defaults. Typical defaults are:

- Development host: the current Mac or `dev-mac` over Tailscale.
- Server SSH alias: `deploymac`.
- Origin: nginx on `127.0.0.1:8080` on the server.
- Local model endpoint: MTPLX on `127.0.0.1:8000` on the development Mac.
- Optional Hermes Compose directory: `~/services/hermes` on the server.

Do not infer a public hostname, deployment slug, account name, or secret. Ask for a missing value only when the requested check cannot proceed without it.

## Workflow

1. Start with read-only status checks and identify which layer is failing.
2. Report the observed state before changing services.
3. If the request authorizes a start, restart, or update, target only the named service.
4. Validate configuration before a restart: run `nginx -t` before nginx changes and `docker compose config --quiet` before Hermes changes.
5. Re-run the relevant origin and public checks after a change.
6. Report commands run, services changed, current health, and any remaining dependency such as sleep, Internet, DNS, or the development Mac being offline.

Read [references/service-operations.md](references/service-operations.md) for the check and recovery order relevant to the requested service.

## Boundaries

- Keep MTPLX and application origins on loopback. Never make model, SSH, Hermes API, or dashboard ports public.
- Reach the server through its Tailscale SSH alias; do not add router port forwards.
- A health request does not authorize upgrades, restarts, DNS edits, tunnel-route edits, or deployments.
- Never print tunnel tokens, API keys, private keys, environment files, or Hermes data files.
- Do not mount the Docker socket, filesystem root, or an entire home directory into an agent container.
- Do not change nginx or Cloudflare configuration during an ordinary static content update.
- Preserve existing releases and configuration backups. Do not use recursive deletion against a service root.
