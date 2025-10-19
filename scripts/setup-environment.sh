#!/bin/bash

# Setup environment variables
export NODE_ENV=${NODE_ENV:-production}
export PATH="/home/aiuser/scripts:/home/aiuser/.local/bin:$PATH"
export DOTNET_ROOT=/usr/share/dotnet
export PATH="$PATH:/usr/share/dotnet"

# Create necessary directories for all AI tools
mkdir -p ~/.config/claude
mkdir -p ~/.config/cursor
mkdir -p ~/.config/copilot
mkdir -p ~/.config/github-copilot
mkdir -p ~/.config/gh
mkdir -p ~/.anthropic
mkdir -p ~/.github
mkdir -p ~/.cursor
mkdir -p ~/.cache
mkdir -p ~/.local/share/github-copilot

# Copy default configs if not exists
if [ ! -f ~/.config/claude/settings.json ]; then
    cp /home/aiuser/.config/claude/settings.json ~/.config/claude/
fi

if [ ! -f ~/.config/copilot/config.yml ]; then
    cp /home/aiuser/.config/copilot/config.yml ~/.config/copilot/
fi

# Fix cursor-agent symlink if it points to wrong location
if [ -L ~/.local/bin/cursor-agent ] && [ ! -e ~/.local/bin/cursor-agent ]; then
    CURSOR_VERSION=$(ls ~/.local/share/cursor-agent/versions/ 2>/dev/null | head -1)
    if [ -n "$CURSOR_VERSION" ]; then
        ln -sf ~/.local/share/cursor-agent/versions/$CURSOR_VERSION/cursor-agent ~/.local/bin/cursor-agent
    fi
fi

# Fix copilot command if it's a script pointing to wrong location
if [ -f ~/.local/bin/copilot ] && grep -q "require.*dist/index.js" ~/.local/bin/copilot 2>/dev/null; then
    # Create a proper wrapper for copilot
    cat > ~/.local/bin/copilot << 'EOF'
#!/bin/bash
cd /usr/local/lib/node_modules/@githubnext/github-copilot-cli && exec node cli.js "$@"
EOF
    chmod +x ~/.local/bin/copilot
fi

echo "Environment setup complete"
