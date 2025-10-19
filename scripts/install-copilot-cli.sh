#!/bin/bash
set -e

echo "Installing GitHub Copilot CLI..."
npm install -g @githubnext/github-copilot-cli

# Verify installation
github-copilot-cli --version

echo "GitHub Copilot CLI installed successfully"
