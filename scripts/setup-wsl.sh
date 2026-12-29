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

# Use our own .NET folder for the rest of this script
export DOTNET_ROOT="$DOTNET_DIR"
export PATH="$DOTNET_DIR:$DOTNET_DIR/tools:$PATH"
mkdir -p "$DOTNET_DIR"

INSTALLER=""

install_dotnet() {
    if [ -z "$INSTALLER" ]; then
        INSTALLER="$(mktemp)"
        curl -fsSL https://dot.net/v1/dotnet-install.sh -o "$INSTALLER"
    fi
    bash "$INSTALLER" --install-dir "$DOTNET_DIR" "$@"
}

# True if $DOTNET_DIR has a matching SDK or runtime
has_dotnet() {
    [ -x "$DOTNET_DIR/dotnet" ] \
        && "$DOTNET_DIR/dotnet" "$1" | grep "$2" >/dev/null
}

# .NET 10 SDK: needed by current ALTool
if has_dotnet --list-sdks '^10\.'; then
    echo ".NET 10 SDK found."
else
    echo "Installing .NET 10 SDK..."
    install_dotnet --channel 10.0
fi

# .NET 8 runtime: kept for older AL tools and extension versions
if has_dotnet --list-runtimes '^Microsoft\.AspNetCore\.App 8\.'; then
    echo ".NET 8 runtime found."
else
    echo "Installing .NET 8 runtime..."
    install_dotnet --channel 8.0 --runtime aspnetcore
fi

# Set DOTNET_ROOT and PATH for future WSL sessions.
# Older DOTNET_ROOT lines are removed so they cannot override this one.
for PROFILE in "$HOME/.bashrc" "$HOME/.profile"; do
    touch "$PROFILE"
    sed -i \
        -e '/^export DOTNET_ROOT=/d' \
        -e '/^export PATH="\$DOTNET_ROOT:/d' \
        "$PROFILE"
    echo 'export DOTNET_ROOT="$HOME/.dotnet"' >> "$PROFILE"
    echo 'export PATH="$DOTNET_ROOT:$HOME/.dotnet/tools:$PATH"' >> "$PROFILE"
done

# Install ALTool, or update whichever package already provides "al"
INSTALLED_ID="$(dotnet tool list --global | awk '$3 == "al" { print $1 }')"

if [ -n "$INSTALLED_ID" ]; then
    echo "Updating ALTool ($INSTALLED_ID)..."
    dotnet tool update --global "$INSTALLED_ID"
else
    echo "Installing ALTool..."
    dotnet tool install --global "$AL_TOOL_ID"
fi

al --version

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

# Check Microsoft AL extension host (the DLL the Vim plugin starts)
echo
echo "Checking Microsoft AL Language Server host..."

FOUND_HOST=0

for HOST in \
    "$HOME"/.vscode-server/extensions/ms-dynamics-smb.al-*/bin/Microsoft.Dynamics.Nav.EditorServices.Host.dll \
    "$HOME"/.vscode-server-insiders/extensions/ms-dynamics-smb.al-*/bin/Microsoft.Dynamics.Nav.EditorServices.Host.dll \
    "$HOME"/.vscode/extensions/ms-dynamics-smb.al-*/bin/Microsoft.Dynamics.Nav.EditorServices.Host.dll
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
echo " Setup finished."
echo "======================================"
echo "Close this terminal and open a new one, or run: source ~/.bashrc"
