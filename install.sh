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

# Check litellm availability (needed for non-anthropic-compat providers)
printf '\n--- litellm proxy (for Gemini / OpenAI / Mistral / etc.) ---\n'
if command -v litellm > /dev/null 2>&1; then
  printf "litellm: found (%s)\n" "$(command -v litellm)"
elif command -v uvx > /dev/null 2>&1; then
  printf "uvx: found — litellm will be auto-run via uvx (no install needed)\n"
else
  printf "litellm: NOT found\n"
  printf "To use non-Anthropic providers, install one of:\n"
  printf "  pip install litellm[proxy]    # install globally\n"
  printf "  brew install uv               # uvx auto-runs litellm on demand\n"
fi
