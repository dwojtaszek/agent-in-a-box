# Multi-stage build for unified AI agent environment
FROM node:22-slim AS base

# Install system dependencies
RUN apt-get update && apt-get install -y --no-install-recommends \
    curl \
    git \
    ca-certificates \
    iptables \
    sudo \
    zsh \
    vim \
    wget \
    apt-transport-https \
    lsb-release \
    gnupg \
    && rm -rf /var/lib/apt/lists/*

# Install Microsoft package repository for .NET
RUN wget https://packages.microsoft.com/config/ubuntu/22.04/packages-microsoft-prod.deb -O packages-microsoft-prod.deb \
    && dpkg -i packages-microsoft-prod.deb \
    && rm packages-microsoft-prod.deb

# Install .NET SDKs
RUN apt-get update && apt-get install -y --no-install-recommends \
    dotnet-sdk-8.0 \
    dotnet-sdk-9.0 \
    && rm -rf /var/lib/apt/lists/*

# Install GitHub CLI
RUN curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg | dd of=/usr/share/keyrings/githubcli-archive-keyring.gpg \
    && chmod go+r /usr/share/keyrings/githubcli-archive-keyring.gpg \
    && echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" | tee /etc/apt/sources.list.d/github-cli.list > /dev/null \
    && apt-get update \
    && apt-get install -y --no-install-recommends gh \
    && rm -rf /var/lib/apt/lists/*

# Create non-root user
ARG USER_UID=1001
ARG USER_GID=1001
RUN if [ "${USER_UID}" = "1001" ] && [ "${USER_GID}" = "1001" ]; then \
        # Default case - use safe IDs that won't conflict \
        groupadd -g 1001 aiuser 2>/dev/null || true && \
        useradd -m -u 1001 -g 1001 -s /bin/zsh aiuser 2>/dev/null || \
        useradd -m -u 1001 -s /bin/zsh aiuser; \
    else \
        # Custom UID/GID provided - try to use them, fallback gracefully \
        groupadd -g ${USER_GID} aiuser 2>/dev/null || true && \
        useradd -m -u ${USER_UID} -g ${USER_GID} -s /bin/zsh aiuser 2>/dev/null || \
        useradd -m -u ${USER_UID} -s /bin/zsh aiuser 2>/dev/null || \
        useradd -m -s /bin/zsh aiuser; \
    fi

# Set working directory
WORKDIR /workspace

# Install Claude Code CLI
FROM base AS claude-installer
RUN npm install -g @anthropic-ai/claude-code

# Install Cursor CLI
FROM base AS cursor-installer
RUN curl https://cursor.com/install -fsS | bash

# Install GitHub Copilot CLI
FROM base AS copilot-installer
RUN npm install -g @githubnext/github-copilot-cli

# Final stage - combine all agents
FROM base AS final

# Copy installed agents from previous stages
COPY --from=claude-installer /usr/local/lib/node_modules/@anthropic-ai/ /usr/local/lib/node_modules/@anthropic-ai/
COPY --from=cursor-installer /root/.local/ /home/aiuser/.local/
COPY --from=copilot-installer /usr/local/lib/node_modules/@githubnext/ /usr/local/lib/node_modules/@githubnext/

# Create wrapper scripts for agents that need to run from their node_modules directory
RUN echo '#!/bin/bash\ncd /usr/local/lib/node_modules/@anthropic-ai/claude-code && exec node /usr/local/lib/node_modules/@anthropic-ai/claude-code/cli.js "$@"' > /usr/local/bin/claude && \
    echo '#!/bin/bash\ncd /usr/local/lib/node_modules/@githubnext/github-copilot-cli && exec node cli.js "$@"' > /usr/local/bin/copilot && \
    chmod +x /usr/local/bin/claude /usr/local/bin/copilot

# Copy scripts and configs
COPY --chown=aiuser:aiuser scripts/ /home/aiuser/scripts/
COPY --chown=aiuser:aiuser config/ /home/aiuser/.config/
COPY --chown=aiuser:aiuser firewall/ /home/aiuser/firewall/
COPY --chown=aiuser:aiuser entrypoint.sh /entrypoint.sh

RUN chmod +x /entrypoint.sh && \
    chmod +x /home/aiuser/scripts/*.sh && \
    mkdir -p /home/aiuser/.cache && \
    mkdir -p /home/aiuser/.config/claude && \
    mkdir -p /home/aiuser/.config/cursor && \
    mkdir -p /home/aiuser/.config/copilot && \
    mkdir -p /home/aiuser/.config/github-copilot && \
    mkdir -p /home/aiuser/.config/gh && \
    mkdir -p /home/aiuser/.anthropic && \
    mkdir -p /home/aiuser/.github && \
    mkdir -p /home/aiuser/.cursor && \
    mkdir -p /home/aiuser/.local/share/github-copilot && \
    mkdir -p /home/aiuser/.local/bin && \
    chown -R aiuser:aiuser /home/aiuser

# Create volumes for persistence - tool settings and workspace
VOLUME ["/workspace", "/home/aiuser/.config", "/home/aiuser/.cache", "/home/aiuser/.anthropic", "/home/aiuser/.github", "/home/aiuser/.cursor", "/home/aiuser/.local"]

# Switch to non-root user
USER aiuser

# Health check
HEALTHCHECK --interval=30s --timeout=5s --start-period=5s --retries=3 \
    CMD node --version || exit 1

ENTRYPOINT ["/entrypoint.sh"]
CMD ["copilot"]
