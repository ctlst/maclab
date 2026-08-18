---
name: deploymaclab
description: Publish or roll back a static site on an installed Maclab server through a Tailscale SSH alias using timestamped releases, atomic symlink switching, nginx origin verification, and public HTTPS checks. Use for static bundles only, not initial installation, stateful apps, or database migrations.
---

# Deploy a Maclab Static Release

Deploy a completed static bundle without changing DNS, Cloudflare Tunnel, or nginx during an ordinary update.

## Required inputs

Resolve these before writing remotely:

- Source bundle directory containing `index.html`.
- Exact app slug.
- Exact public hostname.
- Server SSH alias, normally `deploymac`.
- Remote base, normally `/Users/Shared/selfhosted/apps`.
- Origin port, normally `8080`.

Use [scripts/deploy-static-release.sh](scripts/deploy-static-release.sh) when it fits the environment. Run it with `--dry-run` first for a new target.

## Deployment invariants

- Reject a source without `index.html`.
- Reject symbolic links in the bundle so the public tree cannot reference files outside the release.
- Do not upload `.env` files, private keys, auth files, logs, caches, Git metadata, or unrelated source files.
- Create a new timestamped release; never overwrite an old release in place.
- Switch `current` atomically only after transfer succeeds.
- Preserve previous releases for rollback.
- Verify the nginx origin using `127.0.0.1` plus the exact `Host` header, then verify public HTTPS and representative assets.
- Do not reload nginx for a normal content update.
- Never recursively delete the apps root or use a wildcard as a destructive target.
- Do not use this workflow for a database, server-side state, or migrations.

## Rollback

Inspect the literal release directory, choose a known-good release, atomically repoint `current`, and run the same origin and public checks. Do not delete the failed release during rollback.

## Handoff

Report the public URL, remote release path, origin result, public result, representative asset checks, previous release, and exact rollback target.
