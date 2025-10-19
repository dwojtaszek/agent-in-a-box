#!/bin/bash
set -e

echo "Installing Claude Code CLI..."
npm install -g @anthropic-ai/claude-code

# Verify installation
claude-code --version

echo "Claude Code installed successfully"
