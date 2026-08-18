# Service operations

Use only the section relevant to the request. Commands assume `deploymac` is a working Tailscale-backed SSH alias.

## Full read-only status

Development Mac:

```bash
curl -fsS http://127.0.0.1:8000/health
curl -fsS http://127.0.0.1:8000/v1/models
```

Server reachability and services:

```bash
tailscale ping deploymac
ssh deploymac 'uname -m; sw_vers -productVersion; uptime'
ssh deploymac 'NGINX_BIN="$(brew --prefix)/bin/nginx"; sudo -n "$NGINX_BIN" -t'
ssh deploymac 'BREW_BIN="$(command -v brew)"; sudo -n "$BREW_BIN" services list'
ssh deploymac 'sudo -n launchctl print system/com.cloudflare.cloudflared'
```

If the user supplied a public hostname, verify both layers:

```bash
ssh deploymac "curl -fsSI -H 'Host: PUBLIC_HOST' http://127.0.0.1:8080/"
curl -fsSI https://PUBLIC_HOST/
```

If passwordless sudo is intentionally unavailable, do not weaken sudo configuration. Run the permitted non-sudo checks and report which checks require an interactive administrator.

## nginx

Always validate before starting or reloading:

```bash
ssh deploymac 'NGINX_BIN="$(brew --prefix)/bin/nginx"; sudo "$NGINX_BIN" -t'
```

For a requested reload after a valid configuration change:

```bash
ssh deploymac 'NGINX_BIN="$(brew --prefix)/bin/nginx"; sudo "$NGINX_BIN" -t && sudo "$NGINX_BIN" -s reload'
```

For a requested service restart:

```bash
ssh deploymac 'BREW_BIN="$(command -v brew)"; sudo "$BREW_BIN" services restart nginx'
```

Recheck the loopback origin with the exact `Host` header, then public HTTPS. Do not reload nginx for a normal release symlink update.

## Cloudflare Tunnel

Check the system launch daemon and recent logs without displaying its configuration or token:

```bash
ssh deploymac 'sudo launchctl print system/com.cloudflare.cloudflared'
ssh deploymac 'sudo tail -n 100 /Library/Logs/com.cloudflare.cloudflared.err.log'
ssh deploymac 'sudo tail -n 100 /Library/Logs/com.cloudflare.cloudflared.out.log'
```

If public HTTPS fails but the nginx origin succeeds, check connector health, DNS, and the published hostname. Do not reinstall the connector or rotate its token unless explicitly requested.

## Optional Hermes container

Check Compose without reading its secret-bearing data directory:

```bash
ssh deploymac 'cd ~/services/hermes && docker compose config --quiet'
ssh deploymac 'cd ~/services/hermes && docker compose ps'
ssh deploymac 'cd ~/services/hermes && docker compose logs --tail 100 hermes'
```

For an explicitly requested restart:

```bash
ssh deploymac 'cd ~/services/hermes && docker compose config --quiet && docker compose restart hermes'
```

For an explicitly requested image update:

```bash
ssh deploymac 'cd ~/services/hermes && docker compose config --quiet && docker compose pull && docker compose up -d'
```

Recheck `docker compose ps` and logs. Remember that Docker Desktop on macOS and normal Tailscale access require a logged-in macOS user after reboot.

## Failure order

Diagnose from the inside out:

1. Is the relevant Mac powered, awake, logged in where required, and connected?
2. Does Tailscale reach the target?
3. Is the local service healthy on loopback?
4. Is nginx routing the exact hostname?
5. Is the Cloudflare connector healthy?
6. Does public DNS/HTTPS resolve and respond?

Restart only the failing layer after configuration validation. Do not restart the entire stack as a first diagnostic step.
