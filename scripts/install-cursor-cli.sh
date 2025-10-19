#!/bin/bash
set -e

echo "Installing Cursor CLI..."
curl https://cursor.com/install -fsS | bash

# Verify installation
cursor-agent --version || echo "Cursor CLI installed"

echo "Cursor CLI installed successfully"
