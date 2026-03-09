FROM node:22-bookworm-slim@sha256:9c2c405e3ff9b9afb2873232d24bb06367d649aa3e6259cbe314da59578e81e9

LABEL maintainer="Clarence Health Dev Environment"
LABEL description="AI CLI Dev Container: Claude Code, Gemini CLI, Codex CLI + Web Terminal"

ARG TARGETARCH
ARG TTYD_VERSION=1.7.7
ARG CLAUDE_CODE_VERSION=stable
ARG GEMINI_CLI_VERSION=latest
ARG CODEX_VERSION=latest
ARG BUN_VERSION=1.2.5

ENV LANG=en_US.UTF-8
ENV LANGUAGE=en_US:en
ENV LC_ALL=en_US.UTF-8
ENV HOME=/home/node
ENV WORKSPACE=/workspace
ENV BUN_INSTALL=/home/node/.bun
ENV PATH=/home/node/.bun/bin:/home/node/.local/bin:${PATH}
ENV GH_CONFIG_DIR=/home/node/.config/gh
ENV XDG_CACHE_HOME=/home/node/.cache
ENV XDG_DATA_HOME=/home/node/.local/share

# ── System dependencies ────────────────────────────────────────────────────────
RUN apt-get update && apt-get install -y --no-install-recommends \
    bash-completion \
    ca-certificates \
    curl \
    fd-find \
    fzf \
    gh \
    git \
    gnupg \
    htop \
    jq \
    less \
    locales \
    nano \
    neovim \
    openssh-client \
    python3 \
    python3-pip \
    python3-venv \
    ranger \
    ripgrep \
    tini \
    tree \
    tmux \
    unzip \
    vim \
    wget \
    zip \
    && locale-gen en_US.UTF-8 \
    && rm -rf /var/lib/apt/lists/*

# ── Install ttyd (web terminal) ────────────────────────────────────────────────
RUN set -eux; \
    case "${TARGETARCH}" in \
      amd64) ttyd_arch="x86_64" ;; \
      arm64) ttyd_arch="aarch64" ;; \
      arm) ttyd_arch="armhf" ;; \
      *) echo "Unsupported TARGETARCH: ${TARGETARCH}"; exit 1 ;; \
    esac; \
    curl -fsSL "https://github.com/tsl0922/ttyd/releases/download/${TTYD_VERSION}/SHA256SUMS" -o /tmp/SHA256SUMS; \
    curl -fsSL "https://github.com/tsl0922/ttyd/releases/download/${TTYD_VERSION}/ttyd.${ttyd_arch}" -o /usr/local/bin/ttyd; \
    grep "ttyd.${ttyd_arch}\$" /tmp/SHA256SUMS | sed "s#ttyd.${ttyd_arch}#/usr/local/bin/ttyd#" | sha256sum -c -; \
    chmod +x /usr/local/bin/ttyd; \
    rm -f /tmp/SHA256SUMS

# ── Install AI CLI tools globally ──────────────────────────────────────────────
RUN npm install -g \
    "@google/gemini-cli@${GEMINI_CLI_VERSION}" \
    "@openai/codex@${CODEX_VERSION}" \
    && npm cache clean --force

# ── Install Bun for workspace package installs and test runs ───────────────────
RUN su node -s /bin/bash -c "set -e; export HOME=/home/node BUN_INSTALL=/home/node/.bun PATH=/home/node/.bun/bin:/home/node/.local/bin:\$PATH; curl -fsSL https://bun.sh/install | bash -s -- bun-v${BUN_VERSION}; bun --version >/dev/null"

# ── Prepare persistent directories with node ownership ─────────────────────────
RUN mkdir -p \
    /workspace \
    /home/node/.bun \
    /home/node/.claude \
    /home/node/.cache \
    /home/node/.local/bin \
    /home/node/.local/share \
    /home/node/.gemini \
    /home/node/.codex \
    /home/node/.config \
    /home/node/.ssh \
    && chown -R node:node /workspace /home/node/.bun /home/node/.claude /home/node/.cache /home/node/.local /home/node/.gemini /home/node/.codex /home/node/.config /home/node/.ssh

# ── Install Claude Code via Anthropic's native installer ─────────────────────
RUN su node -s /bin/bash -c "set -e; export HOME=/home/node PATH=/home/node/.local/bin:\$PATH XDG_CACHE_HOME=/home/node/.cache XDG_DATA_HOME=/home/node/.local/share; curl -fsSL https://claude.ai/install.sh | bash -s -- ${CLAUDE_CODE_VERSION}; claude --version >/dev/null"

# ── Shell config ───────────────────────────────────────────────────────────────
RUN cat >> /home/node/.bashrc <<'EOF'

# ── AI CLI Dev Environment ──────────────────────────────────────────────────
export WORKSPACE=/workspace
export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$HOME/.local/bin:$PATH"
export CLAUDE_CONFIG_DIR="$HOME/.claude"
export GEMINI_CONFIG_DIR="$HOME/.gemini"
export CODEX_CONFIG_DIR="$HOME/.codex"
export GH_CONFIG_DIR="$HOME/.config/gh"

alias ll='ls -la --color=auto'
alias fd='fdfind'
alias gs='git status'
alias gc='git commit'
alias gp='git push'
alias gl='git log --oneline -20'
alias v='nvim'
alias vi='nvim'
alias vim='nvim'
alias ra='ranger'

if [ -f /usr/share/bash-completion/bash_completion ]; then
  . /usr/share/bash-completion/bash_completion
fi

if [ -f /usr/share/doc/fzf/examples/key-bindings.bash ]; then
  . /usr/share/doc/fzf/examples/key-bindings.bash
fi

if [ -f /usr/share/doc/fzf/examples/completion.bash ]; then
  . /usr/share/doc/fzf/examples/completion.bash
fi

echo ""
echo "  AI Dev Environment"
echo "  ─────────────────────────────────────"
echo "  claude  -> Claude Code  (Anthropic)"
echo "  gemini  -> Gemini CLI   (Google)"
echo "  codex   -> Codex CLI    (OpenAI)"
echo "  gh      -> GitHub CLI   (GitHub)"
echo "  node    -> Node.js runtime"
echo "  bun     -> Bun runtime/package manager"
echo "  nvim    -> Editor"
echo "  ranger  -> File browser"
echo "  tmux    -> Panes/session manager"
echo "  ─────────────────────────────────────"
echo "  Workspace: /workspace"
echo "  Web layout: left shell, right file browser"
echo ""
EOF

COPY --chmod=755 entrypoint.sh /usr/local/bin/entrypoint.sh
COPY --chmod=755 start-web-terminal.sh /usr/local/bin/start-web-terminal.sh

VOLUME ["/home/node/.claude", "/home/node/.gemini", "/home/node/.codex", "/home/node/.config", "/home/node/.ssh", "/workspace"]

WORKDIR /workspace
EXPOSE 7681

HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
  CMD curl -fsS -H "Cf-Access-Authenticated-User-Email: healthcheck" http://127.0.0.1:7681/ >/dev/null || exit 1

USER node
ENTRYPOINT ["/usr/bin/tini", "--", "/usr/local/bin/entrypoint.sh"]
