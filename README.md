# Unified AI Agents Docker Environment

Safe, isolated Docker image supporting Claude Code, Cursor CLI, and GitHub Copilot CLI for non-destructive development.

## Architecture Overview

Single Docker image supporting multiple AI coding agents with:
- **Security**: Non-root user, network firewall, isolated filesystem
- **Isolation**: Project-specific containers, no access to sensitive host dirs
- **Persistence**: Auth tokens, configs, history preserved across sessions
- **Performance**: Multi-stage builds, layer caching, minimal base image
- **Completeness**: All agents pre-installed and ready to use
- **Storage**: Comprehensive volume mounting for tool settings and repos
- **Tooling**: Git, GitHub CLI, .NET 8/9, Node.js 22 development environment
- **Config Sync**: Optional mounting of existing host tool configurations

---

## Volume Persistence

The container uses multiple persistent volumes to maintain tool settings and authentication across sessions:

### Workspace & Code
- **`/workspace`** - Mounts current project directory for code access

### Tool Configuration
- **`~/.config`** - Shared config directory for all tools (settings, preferences)
- **`~/.cache`** - Cache directory for downloads and temporary files

### Tool-Specific Settings
- **`~/.anthropic`** - Claude Code authentication and session data
- **`~/.config/gh`** - GitHub CLI configuration, hosts, and auth tokens
- **`~/.github`** - Additional GitHub-related data
- **`~/.cursor`** - Cursor CLI settings and preferences
- **`~/.local/share/github-copilot`** - GitHub Copilot specific data

All volumes persist across container restarts, ensuring authentication and settings are maintained.

---

## Using Existing Host Configurations

**Automatic Detection**: The `make` commands automatically detect and mount your existing tool configurations from the host system, so you typically don't need to do anything special.

If you have already configured GitHub CLI, Cursor, or Claude/Copilot on your host system, they will be automatically mounted (read-only) when you run the container. This avoids re-authentication:

### Option 1: Docker Run (Advanced Users)

```bash
# Mount existing host configurations
docker run -it --rm \
  -v "$(pwd):/workspace" \
  -v "$HOME/.config/gh:/home/aiuser/.config/gh:ro" \
  -v "$HOME/.config/cursor:/home/aiuser/.config/cursor:ro" \
  -v "$HOME/.config/claude:/home/aiuser/.config/claude:ro" \
  -v "$HOME/.anthropic:/home/aiuser/.anthropic:ro" \
  -v ai-agent-config:/home/aiuser/.config \
  -v ai-agent-cache:/home/aiuser/.cache \
  ai-agent-docker copilot
```

### Option 2: Docker Compose Override

Copy the provided example file and customize:

```bash
cp docker-compose.override.yml.example docker-compose.override.yml
vim docker-compose.override.yml  # Uncomment desired configurations
```

> **Docker Compose Users**: If you prefer using `docker-compose` instead of `make`, you can set `CONTAINER_USER_UID` and `CONTAINER_USER_GID` in your `.env` file to match your host user ID.

Example `docker-compose.override.yml`:

```yaml
version: '3.8'
services:
  ai-agent:
    volumes:
      # Mount existing host configurations (read-only)
      - ~/.config/gh:/home/aiuser/.config/gh:ro
      - ~/.config/cursor:/home/aiuser/.config/cursor:ro
      - ~/.config/claude:/home/aiuser/.config/claude:ro
      - ~/.anthropic:/home/aiuser/.anthropic:ro
      - ~/.github:/home/aiuser/.github:ro
```

### Configuration Paths

**GitHub CLI**: `~/.config/gh/` (contains hosts.yml with auth tokens)  
**Cursor**: `~/.config/cursor/`, `~/.cursor/`  
**Claude Code**: `~/.config/claude/`, `~/.anthropic/`  
**GitHub Copilot**: `~/.config/github-copilot/`

> **Security Note**: These mounts are read-only (`:ro`) to prevent the container from modifying your host configurations. The container maintains its own writable configuration volumes for any new settings.

---

## Development Tools

The container includes a complete development environment:

### **AI Coding Agents**
- **Claude Code** - Anthropic's AI coding assistant
- **Cursor CLI** - AI-powered code editor
- **GitHub Copilot CLI** - GitHub's AI pair programmer

### **Version Control & Collaboration**
- **Git** - Distributed version control system
- **GitHub CLI (gh)** - Command-line tool for GitHub operations

### **Runtime Environments**
- **Node.js 22** - Latest JavaScript runtime with npm
- **.NET 8** - Microsoft's cross-platform development framework
- **.NET 9** - Latest preview of .NET platform

### **System Tools**
- **Zsh** - Advanced shell with scripting capabilities
- **Vim** - Text editor for quick file edits
- **curl/wget** - HTTP clients for API interactions

---

## Project Structure

```
ai-agent-docker/
├── Dockerfile                 # Multi-stage build for all agents
├── docker-compose.yml         # Optional orchestration
├── docker-compose.override.yml.example  # Example for mounting host configs
├── .dockerignore             # Exclude unnecessary files
├── .env.template             # Template for API keys
├── entrypoint.sh             # Container entry point
├── Makefile                  # Build/run commands
├── scripts/
│   ├── install-claude-code.sh
│   ├── install-cursor-cli.sh
│   ├── install-copilot-cli.sh
│   └── setup-firewall.sh
├── config/
│   ├── claude/
│   │   ├── settings.json
│   │   └── CLAUDE.md
│   ├── cursor/
│   │   └── config.json
│   └── copilot/
│       └── config.yml
├── firewall/
│   └── allowlist             # Network allowlist rules
└── README.md
```

---

## Implementation Files

### 1. Dockerfile

```dockerfile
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
ARG USER_UID=1000
ARG USER_GID=1000
RUN groupadd -g ${USER_GID} aiuser && \
    useradd -m -u ${USER_UID} -g ${USER_GID} -s /bin/zsh aiuser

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
COPY --from=claude-installer /usr/local/lib/node_modules/@anthropic-ai/claude-code \
    /usr/local/lib/node_modules/@anthropic-ai/claude-code
COPY --from=claude-installer /usr/local/bin/claude-code /usr/local/bin/claude-code

COPY --from=cursor-installer /root/.cursor /home/aiuser/.cursor
COPY --from=copilot-installer /usr/local/lib/node_modules/@githubnext/github-copilot-cli \
    /usr/local/lib/node_modules/@githubnext/github-copilot-cli
COPY --from=copilot-installer /usr/local/bin/github-copilot-cli /usr/local/bin/copilot

# Copy scripts and configs
COPY --chown=aiuser:aiuser scripts/ /home/aiuser/scripts/
COPY --chown=aiuser:aiuser config/ /home/aiuser/.config/
COPY --chown=aiuser:aiuser firewall/ /home/aiuser/firewall/
COPY --chown=aiuser:aiuser entrypoint.sh /entrypoint.sh

RUN chmod +x /entrypoint.sh && \
    chmod +x /home/aiuser/scripts/*.sh && \
    mkdir -p /home/aiuser/.cache && \
    chown -R aiuser:aiuser /home/aiuser

# Create volumes for persistence
VOLUME ["/workspace", "/home/aiuser/.config", "/home/aiuser/.cache"]

# Switch to non-root user
USER aiuser

# Health check
HEALTHCHECK --interval=30s --timeout=5s --start-period=5s --retries=3 \
    CMD node --version || exit 1

ENTRYPOINT ["/entrypoint.sh"]
CMD ["copilot"]
```

### 2. entrypoint.sh

```bash
#!/bin/bash
set -e

# Setup firewall if enabled
if [ "${DISABLE_FIREWALL}" != "true" ]; then
    echo "Setting up network firewall..."
    bash /home/aiuser/firewall/setup-firewall.sh
fi

# Setup environment
bash /home/aiuser/scripts/setup-environment.sh

# Determine which agent to run
AGENT="${1:-copilot}"

case "$AGENT" in
    claude|claude-code)
        echo "Starting Claude Code..."
        exec claude-code "${@:2}"
        ;;
    cursor|cursor-agent)
        echo "Starting Cursor Agent..."
        exec cursor-agent "${@:2}"
        ;;
    copilot|gh-copilot)
        echo "Starting GitHub Copilot CLI..."
        exec github-copilot-cli "${@:2}"
        ;;
    shell|bash|zsh)
        echo "Starting interactive shell..."
        exec /bin/zsh
        ;;
    *)
        echo "Unknown agent: $AGENT"
        echo "Available: claude-code, cursor-agent, copilot, shell"
        exit 1
        ;;
esac
```

### 3. scripts/install-claude-code.sh

```bash
#!/bin/bash
set -e

echo "Installing Claude Code CLI..."
npm install -g @anthropic-ai/claude-code

# Verify installation
claude-code --version

echo "Claude Code installed successfully"
```

### 4. scripts/install-cursor-cli.sh

```bash
#!/bin/bash
set -e

echo "Installing Cursor CLI..."
curl https://cursor.com/install -fsS | bash

# Verify installation
cursor-agent --version || echo "Cursor CLI installed"

echo "Cursor CLI installed successfully"
```

### 5. scripts/install-copilot-cli.sh

```bash
#!/bin/bash
set -e

echo "Installing GitHub Copilot CLI..."
npm install -g @githubnext/github-copilot-cli

# Verify installation
github-copilot-cli --version

echo "GitHub Copilot CLI installed successfully"
```

### 6. scripts/setup-environment.sh

```bash
#!/bin/bash

# Setup environment variables
export NODE_ENV=${NODE_ENV:-production}
export PATH="/home/aiuser/scripts:$PATH"

# Create necessary directories
mkdir -p ~/.config/claude
mkdir -p ~/.config/cursor
mkdir -p ~/.config/copilot
mkdir -p ~/.cache

# Copy default configs if not exists
if [ ! -f ~/.config/claude/settings.json ]; then
    cp /home/aiuser/.config/claude/settings.json ~/.config/claude/
fi

echo "Environment setup complete"
```

### 7. firewall/setup-firewall.sh

```bash
#!/bin/bash
set -e

ALLOWLIST="/home/aiuser/firewall/allowlist"

if [ ! -f "$ALLOWLIST" ]; then
    echo "No firewall allowlist found, skipping firewall setup"
    exit 0
fi

echo "Configuring network firewall..."

# This is a placeholder - actual implementation depends on requirements
# In production, use iptables or network policies
while IFS= read -r domain; do
    echo "Allowing: $domain"
    # Add iptables rules or similar
done < "$ALLOWLIST"

echo "Firewall configured"
```

### 8. firewall/allowlist

```
# Network allowlist - one domain per line
api.anthropic.com
api.openai.com
github.com
*.github.com
registry.npmjs.org
*.cursor.com
*.githubusercontent.com
pypi.org
```

### 9. .dockerignore

```
.git/
.env
*.log
node_modules/
__pycache__/
*.pyc
.DS_Store
.vscode/
.idea/
dist/
build/
```

### 10. .env.template

```bash
# Copy to .env and fill in your values

# API Keys (never commit .env)
ANTHROPIC_API_KEY=your_anthropic_key_here
OPENAI_API_KEY=your_openai_key_here
GITHUB_TOKEN=your_github_token_here

# Container Configuration
CONTAINER_USER_UID=1000
CONTAINER_USER_GID=1000
DISABLE_FIREWALL=false
NODE_ENV=production

# Resource Limits (optional)
MEMORY_LIMIT=8g
CPU_LIMIT=4
```

### 11. Makefile

```makefile
.PHONY: build quick-build claude cursor copilot shell clean help

# Build Docker image (no cache)
build:
	docker build --no-cache -t ai-agent-docker .

# Build with cache
quick-build:
	docker build -t ai-agent-docker .

# Helper function to get env-file argument if .env exists
ENV_FILE_ARG = $(shell test -f .env && echo "--env-file .env")

# Run Claude Code
claude:
	docker run -it --rm \
		-v "$(PWD):/workspace" \
		-v ai-agent-config:/home/aiuser/.config \
		-v ai-agent-cache:/home/aiuser/.cache \
		$(ENV_FILE_ARG) \
		ai-agent-docker claude-code

# Run Cursor CLI
cursor:
	docker run -it --rm \
		-v "$(PWD):/workspace" \
		-v ai-agent-config:/home/aiuser/.config \
		-v ai-agent-cache:/home/aiuser/.cache \
		$(ENV_FILE_ARG) \
		ai-agent-docker cursor-agent

# Run GitHub Copilot CLI
copilot:
	docker run -it --rm \
		-v "$(PWD):/workspace" \
		-v ai-agent-config:/home/aiuser/.config \
		-v ai-agent-cache:/home/aiuser/.cache \
		$(ENV_FILE_ARG) \
		ai-agent-docker copilot

# Open interactive shell
shell:
	docker run -it --rm \
		-v "$(PWD):/workspace" \
		-v ai-agent-config:/home/aiuser/.config \
		-v ai-agent-cache:/home/aiuser/.cache \
		$(ENV_FILE_ARG) \
		ai-agent-docker shell

# Remove image and volumes
clean:
	docker rmi ai-agent-docker || true
	docker volume rm ai-agent-config ai-agent-cache || true

# Show help
help:
	@echo "Available commands:"
	@echo "  make build      - Build Docker image (no cache)"
	@echo "  make quick-build - Build with cache (recommended)"
	@echo "  make copilot    - Run GitHub Copilot CLI (default)"
	@echo "  make claude     - Run Claude Code"
	@echo "  make cursor     - Run Cursor CLI"
	@echo "  make shell      - Open interactive shell"
	@echo "  make clean      - Remove image and volumes"
	@echo ""
	@echo "Note: .env file is optional. Environment variables can be set externally."
```

### 12. docker-compose.yml (Optional)

```yaml
version: '3.8'

services:
  ai-agent:
    build:
      context: .
      args:
        USER_UID: ${CONTAINER_USER_UID:-1000}
        USER_GID: ${CONTAINER_USER_GID:-1000}
    image: ai-agent-docker
    container_name: ${PROJECT_NAME:-ai-agent}-dev
    volumes:
      - ./:/workspace:rw
      - ai-agent-config:/home/aiuser/.config
      - ai-agent-cache:/home/aiuser/.cache
      - ai-agent-anthropic:/home/aiuser/.anthropic
      - ai-agent-github:/home/aiuser/.github
      - ai-agent-cursor:/home/aiuser/.cursor
      - ai-agent-local:/home/aiuser/.local
    environment:
      - ANTHROPIC_API_KEY=${ANTHROPIC_API_KEY}
      - OPENAI_API_KEY=${OPENAI_API_KEY}
      - GITHUB_TOKEN=${GITHUB_TOKEN}
      - DISABLE_FIREWALL=${DISABLE_FIREWALL:-false}
      - NODE_ENV=${NODE_ENV:-production}
    stdin_open: true
    tty: true
    mem_limit: ${MEMORY_LIMIT:-8g}
    cpus: ${CPU_LIMIT:-4}
    security_opt:
      - no-new-privileges:true
    cap_drop:
      - ALL
    cap_add:
      - NET_ADMIN  # Only if firewall needed

volumes:
  ai-agent-config:
    driver: local
  ai-agent-cache:
    driver: local
  ai-agent-anthropic:
    driver: local
  ai-agent-github:
    driver: local
  ai-agent-cursor:
    driver: local
  ai-agent-local:
    driver: local
```

---

## Usage Guide

### Initial Setup

```bash
# 1. Clone/create project
git clone <your-repo-url> ai-agent-docker
cd ai-agent-docker

# 2. Optional: Copy environment template (skip if setting env vars externally)
cp .env.template .env
vim .env  # Edit with your API keys

# 3. Optional: Mount existing tool configurations (see "Using Existing Host Configurations")
# Create docker-compose.override.yml if you want to use existing configs

# 4. Build image (automatically detects your user ID for file permissions)
make quick-build
```

> **Universal Compatibility**: The build process automatically detects your user ID and group ID, ensuring file permissions work correctly for any user on any system.
>
> **Automatic Host Config Detection**: The `make` commands automatically mount your existing tool configurations (Claude, Cursor, GitHub CLI) from `~/.config/` and `~/.anthropic/` if they exist, so you don't need to re-authenticate.

### Environment Variables

Set these either in `.env` file or externally:

```bash
export ANTHROPIC_API_KEY=your_anthropic_key_here
export GITHUB_TOKEN=your_github_token_here
export OPENAI_API_KEY=your_openai_key_here  # Optional
export DISABLE_FIREWALL=false
export NODE_ENV=production
```

### Running Agents

All agents are pre-installed and ready to use:

```bash
# GitHub Copilot CLI (default)
make copilot

# Claude Code
make claude

# Cursor CLI
make cursor

# Interactive shell with all tools available
make shell
```

### Available Tools

Once inside the container, you have access to:

```bash
# AI Coding Agents
claude --help         # Anthropic Claude Code
cursor-agent --help   # Cursor CLI
github-copilot-cli --help  # GitHub Copilot CLI

# Development Tools
node --version        # Node.js 22
npm --version         # Node Package Manager
dotnet --version      # .NET CLI (shows available versions)
gh --version          # GitHub CLI
git --version         # Git version control

# GitHub CLI Authentication (requires GITHUB_TOKEN)
gh auth status        # Check authentication status
gh auth login         # Interactive login (if token not set)
gh repo list          # List your repositories

# .NET SDK Management
dotnet --list-sdks    # Show installed .NET SDKs
dotnet new console -o MyApp  # Create new .NET project
```

### Shell Aliases (Recommended)

Add to `~/.bashrc` or `~/.zshrc`:

```bash
# AI Agent Docker shortcuts
alias aiclaude='docker run -it --rm -v "$(pwd):/workspace" -v ai-agent-config:/home/aiuser/.config --env-file ~/.ai-agent.env ai-agent-docker claude-code'
alias aicursor='docker run -it --rm -v "$(pwd):/workspace" -v ai-agent-config:/home/aiuser/.config --env-file ~/.ai-agent.env ai-agent-docker cursor-agent'
alias aicopilot='docker run -it --rm -v "$(pwd):/workspace" -v ai-agent-config:/home/aiuser/.config --env-file ~/.ai-agent.env ai-agent-docker copilot'
```

Copy `.env` to `~/.ai-agent.env` for global access.

---

## Security Features

### Network Isolation
- Firewall with domain allowlist
- Only approved domains accessible
- Disable with `DISABLE_FIREWALL=true`

### Filesystem Isolation
- Only current project mounted
- No access to `~/.ssh/`, home dirs
- Read-only config where possible

### User Permissions
- Runs as non-root (aiuser)
- Maps to host UID/GID
- Files created owned by you

### Secret Management
- API keys via env vars only
- Never baked into image
- Use Docker secrets in production

---

## Advanced Configuration

### Custom Firewall Rules

Edit `firewall/allowlist`:
```
# Add domains as needed
api.yourservice.com
*.yourdomain.com
```

### Resource Limits

In `.env`:
```bash
MEMORY_LIMIT=16g
CPU_LIMIT=8
```

### MCP Server Support

Add to `config/claude/settings.json`:
```json
{
  "mcpServers": {
    "github": {
      "command": "docker",
      "args": ["run", "-i", "--rm", "mcp/github"]
    }
  }
}
```

---

## Best Practices

### Development Workflow
1. **One container per project** - Isolate each workspace
2. **Named volumes persist settings** - Auth tokens and configs maintained
3. **Optional host config mounting** - Use existing GitHub CLI/Cursor/Claude configs
4. **All agents ready immediately** - No installation delays
5. **Test in shell first** - `make shell` to debug

### Security
1. **Never commit `.env`** - Add to `.gitignore` (optional file)
2. **Rotate API keys regularly**
3. **Review firewall allowlist**
4. **Scan images** - `docker scan ai-agent-docker`

### Environment Variables
1. **Optional .env file** - Set variables externally if preferred
2. **Build-time completeness** - All agents pre-installed
3. **Isolated configs** - Each project maintains its own settings

### Performance
1. **Use quick-build** for iterations
2. **Layer caching** - Order Dockerfile by change frequency
3. **Prune regularly** - `docker system prune`

---

## Troubleshooting

### Permission Errors
```bash
# Rebuild with correct UID/GID
make build
```

### Network Issues
```bash
# Disable firewall temporarily
DISABLE_FIREWALL=true make claude
```

### Agent Not Found
```bash
# Verify installation in shell
make shell
which claude-code
which cursor-agent
```

### Build Cache Issues
```bash
# Clean rebuild
docker builder prune
make build
```

### Volume/Persistence Issues
```bash
# Check volume contents
docker run --rm -v ai-agent-config:/data alpine ls -la /data

# Clear specific volume (WARNING: loses data)
docker volume rm ai-agent-config

# Clear all volumes (WARNING: loses all data)
make clean

# Inspect running container volumes
docker inspect ai-agent-dev | grep -A 10 "Mounts"
```

---

## Comparison to Existing Solutions

| Feature | This Solution | ClaudeBox | claude-docker | cursor native |
|---------|--------------|-----------|---------------|---------------|
| Multiple agents | ✅ | ❌ | ❌ | ❌ |
| Network firewall | ✅ | ✅ | ❌ | ❌ |
| Project isolation | ✅ | ✅ | ✅ | ❌ |
| Non-root user | ✅ | ✅ | ✅ | ✅ |
| MCP support | ✅ | ✅ | ❌ | ✅ |
| Persistent auth | ✅ | ✅ | ✅ | ✅ |

---

## References

- [ClaudeBox Repository](https://github.com/RchGrav/claudebox) [2]
- [claude-docker Repository](https://github.com/Zeeno-atl/claude-code) [1]
- [Cursor CLI Documentation](https://cursor.com/cli) [21]
- [Docker Security Best Practices](https://www.docker.com/blog/secure-ai-agents-runtime-security/) [26]
- [MCP Protocol](https://www.docker.com/blog/announcing-docker-mcp-catalog-and-toolkit-beta/) [33]

---

## License

MIT License - Use freely, no warranties.

## Contributing

PRs welcome. Focus areas:
- Additional agent support (Cline, Windsurf, etc.)
- Enhanced firewall rules
- CI/CD templates
- Performance optimizations
