# Operations Guide

## Deployment Contract

- Coolify deploys this application on the Ubuntu VM.
- The service listens on container port `7681` and binds to the VM's LAN interface by default.
- A separately managed shared `cloudflared` tunnel forwards your chosen hostname to `http://192.168.1.197:7681`.
- Cloudflare Access protects that hostname.
- Because `cloudflared` is on a different device, the terminal must be reachable from that device over your internal network.
- `ttyd` does not enforce its own auth header by default in this mode; trust is delegated to the Cloudflare layer.

## Cloudflare Setup

Example tunnel ingress:

```yaml
ingress:
  - hostname: devbox.example.com
    service: http://192.168.1.197:7681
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
- Set `TTYD_BIND_HOST=0.0.0.0` in Coolify so the separate tunnel host can reach the service
- Optional: set `TTYD_SESSION_NAME` if you want the browser terminal to attach to a custom shared `tmux` session name
- Optional: set `TTYD_FILE_BROWSER_CMD` if you want the right-hand `tmux` pane to open something other than `ranger /workspace`
- Optional: set `TTYD_TMUX_MOUSE=off` if you want browser drag-selection instead of `tmux` mouse handling
- Suggested starting resources: 2 vCPU and 4 GiB RAM reserved for the app, increased if you compile large projects inside the workspace
- Logs: review the deployment logs after each release and confirm the container reaches `healthy`
- Prefer a host firewall rule that limits `7681/tcp` to the IP of your tunnel host instead of exposing it broadly to the whole LAN

## First-Time Login

Open the Cloudflare-protected hostname and complete CLI sign-in inside the terminal:

```bash
claude login
gemini auth login
codex
gh auth login
```

These commands populate persistent Docker volumes and should only be needed once per environment.

The default browser terminal opens a shared `tmux` session with:

- left pane: login shell for AI CLIs plus `node`, `npm`, `npx`, `bun`, and normal terminal work
- right pane: `ranger /workspace`, returning to a shell after exit

Shell quality-of-life defaults:

- `Tab` completion through `bash-completion`
- `Ctrl-R` fuzzy history through `fzf`
- `v`, `vi`, `vim` mapped to `nvim`
- `ra` mapped to `ranger`
- `tmux` mouse mode defaults to `on`

Copy/paste behavior:

- When `TTYD_TMUX_MOUSE=on`, `tmux` captures mouse drag events. Use `tmux` copy mode or try `Shift` plus drag in the browser if your client supports bypassing mouse reporting.
- When `TTYD_TMUX_MOUSE=off`, the browser can use normal drag-selection for local clipboard copy.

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
4. Confirm the app is bound to the expected VM interface and reachable from the tunnel host at `192.168.1.197:7681`.
5. Open the Cloudflare hostname and verify the terminal loads after Access authentication.
6. Check that `claude`, `gemini`, `codex`, `gh`, `node`, and `bun` still start successfully inside the session.
