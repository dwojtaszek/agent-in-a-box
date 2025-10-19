.PHONY: build quick-build claude cursor copilot shell clean help

# Build Docker image (no cache)
build:
	docker build --no-cache \
		--build-arg USER_UID=$(shell id -u) \
		--build-arg USER_GID=$(shell id -g) \
		-t ai-agent-docker .

# Build with cache
quick-build:
	docker build \
		--build-arg USER_UID=$(shell id -u) \
		--build-arg USER_GID=$(shell id -g) \
		-t ai-agent-docker .

# Helper function to get env-file argument if .env exists
ENV_FILE_ARG = $(shell test -f .env && echo "--env-file .env")

# Helper functions to mount host config directories if they exist
CLAUDE_HOST_MOUNT = $(shell test -d ~/.config/claude && echo "-v ~/.config/claude:/home/aiuser/.config/claude:ro")
ANTHROPIC_HOST_MOUNT = $(shell test -d ~/.anthropic && echo "-v ~/.anthropic:/home/aiuser/.anthropic:ro")
CURSOR_HOST_MOUNT = $(shell test -d ~/.config/cursor && echo "-v ~/.config/cursor:/home/aiuser/.config/cursor:ro")
GITHUB_HOST_MOUNT = $(shell test -d ~/.config/gh && echo "-v ~/.config/gh:/home/aiuser/.config/gh:ro")

# Run Claude Code
claude:
	docker run -it --rm \
		-v "$(PWD):/workspace" \
		-v ai-agent-config:/home/aiuser/.config \
		-v ai-agent-cache:/home/aiuser/.cache \
		-v ai-agent-anthropic:/home/aiuser/.anthropic \
		-v ai-agent-github:/home/aiuser/.github \
		-v ai-agent-cursor:/home/aiuser/.cursor \
		-v ai-agent-local:/home/aiuser/.local \
		$(CLAUDE_HOST_MOUNT) \
		$(ANTHROPIC_HOST_MOUNT) \
		$(ENV_FILE_ARG) \
		ai-agent-docker claude

# Run Cursor CLI
cursor:
	docker run -it --rm \
		-v "$(PWD):/workspace" \
		-v ai-agent-config:/home/aiuser/.config \
		-v ai-agent-cache:/home/aiuser/.cache \
		-v ai-agent-anthropic:/home/aiuser/.anthropic \
		-v ai-agent-github:/home/aiuser/.github \
		-v ai-agent-cursor:/home/aiuser/.cursor \
		-v ai-agent-local:/home/aiuser/.local \
		$(CURSOR_HOST_MOUNT) \
		$(ENV_FILE_ARG) \
		ai-agent-docker cursor-agent

# Run GitHub Copilot CLI
copilot:
	docker run -it --rm \
		-v "$(PWD):/workspace" \
		-v ai-agent-config:/home/aiuser/.config \
		-v ai-agent-cache:/home/aiuser/.cache \
		-v ai-agent-anthropic:/home/aiuser/.anthropic \
		-v ai-agent-github:/home/aiuser/.github \
		-v ai-agent-cursor:/home/aiuser/.cursor \
		-v ai-agent-local:/home/aiuser/.local \
		$(GITHUB_HOST_MOUNT) \
		$(ENV_FILE_ARG) \
		ai-agent-docker copilot

# Open interactive shell
shell:
	docker run -it --rm \
		-v "$(PWD):/workspace" \
		-v ai-agent-config:/home/aiuser/.config \
		-v ai-agent-cache:/home/aiuser/.cache \
		-v ai-agent-anthropic:/home/aiuser/.anthropic \
		-v ai-agent-github:/home/aiuser/.github \
		-v ai-agent-cursor:/home/aiuser/.cursor \
		-v ai-agent-local:/home/aiuser/.local \
		$(CLAUDE_HOST_MOUNT) \
		$(ANTHROPIC_HOST_MOUNT) \
		$(CURSOR_HOST_MOUNT) \
		$(GITHUB_HOST_MOUNT) \
		$(ENV_FILE_ARG) \
		ai-agent-docker shell

# Remove image and volumes
clean:
	docker rmi ai-agent-docker || true
	docker volume rm ai-agent-config ai-agent-cache ai-agent-anthropic ai-agent-github ai-agent-cursor ai-agent-local || true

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
