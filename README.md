# Production-Ready AI CLI Dev Environment

Coolify-deployable Docker container for Claude Code, Gemini CLI, Codex CLI, and GitHub CLI with OAuth session persistence, shell completion, a browser terminal, and a deployment model designed for a Cloudflare Tunnel plus Cloudflare Access.

## Supported Production Topology

- Coolify runs this Compose app on your Ubuntu VM.
- The app binds `ttyd` to the VM's LAN interface by default.
- Your existing shared `cloudflared` tunnel routes a hostname to `http://192.168.1.197:7681`.
- Cloudflare Access is the required identity layer in front of that hostname.
- `ttyd` itself does not require an auth header by default; access control is delegated to Cloudflare.

This repo is not designed for direct internet exposure from Coolify. Do not attach a public Coolify domain to this service.

## What Is Included

| Tool | Command | Persistent path |
|------|---------|-----------------|
| Claude Code | `claude` | `~/.claude/` |
| Gemini CLI | `gemini` | `~/.gemini/` |
| Codex CLI | `codex` | `~/.codex/` |
| GitHub CLI | `gh` | `~/.config/gh/` |
| Node.js | `node`, `npm`, `npx` | image-provided |
| Bun | `bun` | `~/.bun/` |
| Neovim | `nvim` | `~/.config/nvim/` |
| Ranger | `ranger` | `~/.config/ranger/` |
| Tmux | `tmux` | in-memory session |

Plus `bash-completion`, `fzf`, `git`, `python3`, `tree`, `ripgrep`, `jq`, and common terminal tooling.

## Default Terminal Layout

When opened through `ttyd`, the browser terminal starts a shared `tmux` session:

- Left pane: interactive shell for `claude`, `codex`, `gemini`, `gh`, `node`, `npm`, `npx`, `bun`, and normal terminal work
- Right pane: `ranger` opened at `/workspace`, falling back to a shell when you quit it

Useful defaults:

- `Tab`: shell completion through `bash-completion`
- `Ctrl-R`: fuzzy shell history search through `fzf`
- `v`, `vi`, `vim`: open `nvim`
- `ra`: open `ranger`
- `tmux` mouse mode: on by default for pane switching, scrolling, and selection inside `tmux` copy mode

Copy/paste note:

- With `TTYD_TMUX_MOUSE=on`, mouse drag is handled by `tmux`, so use `tmux` copy mode for selection or try `Shift` while dragging in the browser.
- Set `TTYD_TMUX_MOUSE=off` if you prefer normal browser drag-selection and local clipboard copy over `tmux` mouse support.

## Deploying To Coolify

1. Add this repo to Coolify as a Docker Compose application.
2. Do not assign a public domain in Coolify.
3. Use the default LAN bind so your separate tunnel host can reach the VM:

   ```env
   TTYD_BIND_HOST=0.0.0.0
   HOST_TTYD_PORT=7681
   TTYD_MAX_CLIENTS=1
   TTYD_AUTH_HEADER=
   TTYD_CHECK_ORIGIN=false
   TTYD_TMUX_MOUSE=on
   ```

4. Deploy the application.
5. Point your existing shared Cloudflare Tunnel at `http://192.168.1.197:7681`.
6. Protect that hostname with a Cloudflare Access policy that only allows your identity.
7. Restrict access to that VM port with your LAN firewall if possible so only the tunnel host can reach it.

## First Login

Authenticate each CLI once inside the browser terminal:

```bash
claude login
gemini auth login
codex
gh auth login
```

The resulting session/config state persists in Docker volumes and survives restarts and redeploys.

JavaScript/TypeScript projects can then use either runtime directly:

```bash
bun install
bun test
```

## Persistence Model

This setup uses explicitly named Docker volumes on the Ubuntu VM:

| Volume | Purpose |
|--------|---------|
| `ai-dev-box-workspace` | Working tree and project files in `/workspace` |
| `ai-dev-box-claude-credentials` | Claude Code session state |
| `ai-dev-box-gemini-credentials` | Gemini CLI session state |
| `ai-dev-box-codex-credentials` | Codex CLI session/config state |
| `ai-dev-box-xdg-config` | Shared XDG config, including GitHub CLI auth in `~/.config/gh/`, Neovim config, and Ranger config |
| `ai-dev-box-ssh-keys` | SSH keys for Git access |

## Validation

Run the full local validation flow before shipping changes:

```bash
make validate
```

That command validates Compose, builds the image, starts the stack on a temporary host port, waits for container health, verifies the app is running as a non-root user, checks the configured bind host, and confirms the terminal responds.

## Operations Guide

See [docs/operations.md](docs/operations.md) for:

- Cloudflare Tunnel and Access setup expectations
- LAN-exposed VM deployment expectations for a remote tunnel host
- Coolify production settings
- Backup and restore procedures for Docker volumes
- Redeploy and verification checklist
