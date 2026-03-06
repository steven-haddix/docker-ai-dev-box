# Operations Guide

## Deployment Contract

- Coolify deploys this application on the Ubuntu VM.
- The service listens on container port `7681` and binds only to `127.0.0.1` on the VM.
- A separately managed shared `cloudflared` tunnel forwards your chosen hostname to `http://127.0.0.1:7681`.
- Cloudflare Access protects that hostname and injects `Cf-Access-Authenticated-User-Email`.

## Cloudflare Setup

Example tunnel ingress:

```yaml
ingress:
  - hostname: devbox.example.com
    service: http://127.0.0.1:7681
  - service: http_status:404
```

Recommended Access policy:

- Application type: Self-hosted
- Session duration: short-lived, reauthentication required
- Policy: allow only your Cloudflare identity
- Optional hardening: device posture or Warp requirement

## Coolify Settings

- Deployment type: Docker Compose
- Public domain: none
- Restart policy: `unless-stopped`
- Suggested starting resources: 2 vCPU and 4 GiB RAM reserved for the app, increased if you compile large projects inside the workspace
- Logs: review the deployment logs after each release and confirm the container reaches `healthy`

## First-Time Login

Open the Cloudflare-protected hostname and complete CLI sign-in inside the terminal:

```bash
claude login
gemini auth login
codex
```

These commands populate persistent Docker volumes and should only be needed once per environment.

## Backup

List the managed volumes:

```bash
docker volume ls | grep '^local' | grep 'ai-dev-box-'
```

Archive a volume from the VM:

```bash
docker run --rm \
  -v ai-dev-box-workspace:/source:ro \
  -v "$PWD:/backup" \
  alpine:3.20 \
  sh -c 'tar -czf /backup/ai-dev-box-workspace.tgz -C /source .'
```

Repeat for each credential/config volume you want to preserve.

## Restore

Restore a backup into an existing volume:

```bash
docker run --rm \
  -v ai-dev-box-workspace:/target \
  -v "$PWD:/backup:ro" \
  alpine:3.20 \
  sh -c 'cd /target && tar -xzf /backup/ai-dev-box-workspace.tgz'
```

After restoring credential volumes, redeploy the app and verify the CLI sessions are still present.

## Redeploy Checklist

1. Run `make validate` from the repo.
2. Deploy from Coolify.
3. Confirm the container status is `healthy`.
4. Confirm the app is still bound only to `127.0.0.1`.
5. Open the Cloudflare hostname and verify the terminal loads after Access authentication.
6. Check that `claude`, `gemini`, and `codex` still start successfully inside the session.
