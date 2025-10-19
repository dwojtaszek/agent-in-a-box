#!/bin/bash
set -e

# Setup firewall if enabled and we have root privileges
if [ "${DISABLE_FIREWALL}" != "true" ] && [ "$EUID" -eq 0 ]; then
    echo "Setting up network firewall..."
    bash /home/aiuser/firewall/setup-firewall.sh
elif [ "${DISABLE_FIREWALL}" != "true" ] && [ "$EUID" -ne 0 ]; then
    echo "Skipping firewall setup (running as non-root user)"
fi

# Setup environment
source /home/aiuser/scripts/setup-environment.sh

# Determine which agent to run
AGENT="${1:-copilot}"

case "$AGENT" in
claude|claude-code)
echo "Starting Claude Code..."
exec claude "${@:2}"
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
sh|ash|dash)
echo "Starting shell..."
exec /bin/sh "${@:2}"
;;
*)
        # Try to execute as a command
        if command -v "$AGENT" >/dev/null 2>&1; then
            echo "Running command: $AGENT"
            exec "$@"
        else
            echo "Unknown agent/command: $AGENT"
            echo "Available agents: claude-code, cursor-agent, copilot, shell"
            echo "Available commands: node, dotnet, gh, git, etc."
            exit 1
        fi
        ;;
esac
