#!/usr/bin/env bash
set -euo pipefail

DOTNET_DIR="$HOME/.dotnet"
AL_TOOL_ID="Microsoft.Dynamics.BusinessCentral.Development.Tools"

echo "======================================"
echo " Business Central AL - WSL Setup"
echo "======================================"

# Check curl
if ! command -v curl >/dev/null 2>&1; then
    echo "Installing curl..."
    sudo apt update
    sudo apt install -y curl
fi

# Install .NET SDK if missing
if ! command -v dotnet >/dev/null 2>&1; then
    echo "Installing .NET 8 SDK..."

    mkdir -p "$DOTNET_DIR"

    curl -fsSL https://dot.net/v1/dotnet-install.sh \
        -o /tmp/dotnet-install.sh

    bash /tmp/dotnet-install.sh \
        --channel 8.0 \
        --install-dir "$DOTNET_DIR"
else
    echo ".NET found:"
    dotnet --version
fi

# Configure .NET environment
export DOTNET_ROOT="$DOTNET_DIR"
export PATH="$DOTNET_DIR:$DOTNET_DIR/tools:$PATH"

# Persist PATH for future WSL sessions
for PROFILE in "$HOME/.bashrc" "$HOME/.profile"; do
    touch "$PROFILE"

    grep -Fqx 'export DOTNET_ROOT="$HOME/.dotnet"' "$PROFILE" \
        || echo 'export DOTNET_ROOT="$HOME/.dotnet"' >> "$PROFILE"

    grep -Fqx 'export PATH="$DOTNET_ROOT:$HOME/.dotnet/tools:$PATH"' "$PROFILE" \
        || echo 'export PATH="$DOTNET_ROOT:$HOME/.dotnet/tools:$PATH"' >> "$PROFILE"
done

# Install ALTool if missing
if ! command -v al >/dev/null 2>&1; then
    echo "Installing ALTool..."

    dotnet tool install --global "$AL_TOOL_ID" \
        || dotnet tool update --global "$AL_TOOL_ID"
else
    echo "ALTool found:"
    al --version || true
fi

# Check VS Code CLI
if command -v code >/dev/null 2>&1; then
    echo "VS Code CLI found."

    echo "Installing Microsoft AL Language extension..."
    code --install-extension ms-dynamics-smb.al --force \
        || echo "Extension installation failed. Install AL Language manually in the WSL VS Code window."
else
    echo "VS Code 'code' command not found in WSL."
    echo "Open your project from WSL using: code ."
    echo "Then install Microsoft's AL Language extension in the WSL Extensions view."
fi

# Check Microsoft AL extension host
echo
echo "Checking Microsoft AL Language Server host..."

FOUND_HOST=0

for HOST in \
    "$HOME"/.vscode-server/extensions/ms-dynamics-smb.al-*/bin/linux/Microsoft.Dynamics.Nav.EditorServices.Host \
    "$HOME"/.vscode-server-insiders/extensions/ms-dynamics-smb.al-*/bin/linux/Microsoft.Dynamics.Nav.EditorServices.Host \
    "$HOME"/.vscode/extensions/ms-dynamics-smb.al-*/bin/linux/Microsoft.Dynamics.Nav.EditorServices.Host
do
    if [ -f "$HOST" ]; then
        echo "Found: $HOST"
        FOUND_HOST=1
    fi
done

if [ "$FOUND_HOST" -eq 0 ]; then
    echo "AL Language Server host not found yet."
    echo "Open a WSL-connected VS Code window and install AL Language there."
fi

echo
echo "======================================"
echo " Setup check finished."
echo "======================================"
echo "Restart your WSL terminal or run: source ~/.bashrc"
