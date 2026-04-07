#!/bin/sh
set -e

BIN_DIR="$HOME/.local/bin"
mkdir -p "$BIN_DIR"

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

cp "$SCRIPT_DIR/cc-gateway" "$BIN_DIR/cc-gateway"
cp "$SCRIPT_DIR/cc-gateway-lib.sh" "$BIN_DIR/cc-gateway-lib.sh"
chmod +x "$BIN_DIR/cc-gateway"

printf "Installed cc-gateway to %s\n" "$BIN_DIR"

# Check PATH
case ":$PATH:" in
  *":$BIN_DIR:"*) ;;
  *)
    printf "\nWARNING: %s is not in your PATH.\n" "$BIN_DIR"
    printf "Add this to ~/.zshrc or ~/.bashrc:\n"
    printf '  export PATH="$HOME/.local/bin:$PATH"\n\n'
    ;;
esac

printf "Run 'cc-gateway add <name>' to get started.\n"
