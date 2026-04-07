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

# Ensure litellm is available (needed for non-anthropic-compat providers)
printf '\n--- litellm proxy ---\n'

if command -v litellm > /dev/null 2>&1; then
  printf "litellm: found (%s)\n" "$(command -v litellm)"

elif command -v uvx > /dev/null 2>&1; then
  printf "uvx: found — litellm will run via uvx automatically\n"

else
  printf "litellm not found, installing...\n"

  # Find a Python >= 3.10
  PYTHON=""
  for py in python3.13 python3.12 python3.11 python3.10 python3; do
    if command -v "$py" > /dev/null 2>&1; then
      ver="$("$py" -c 'import sys; print(sys.version_info >= (3,10))' 2>/dev/null)"
      if [ "$ver" = "True" ]; then
        PYTHON="$py"
        break
      fi
    fi
  done

  if [ -n "$PYTHON" ]; then
    printf "Using %s\n" "$PYTHON"
    "$PYTHON" -m pip install --quiet --break-system-packages 'litellm[proxy]' 2>/dev/null \
      || "$PYTHON" -m pip install --quiet 'litellm[proxy]'
    if command -v litellm > /dev/null 2>&1; then
      printf "litellm: installed (%s)\n" "$(command -v litellm)"
    else
      # pip installed it but not in PATH — find and symlink
      litellm_bin="$("$PYTHON" -c 'import sysconfig; print(sysconfig.get_path("scripts"))' 2>/dev/null)/litellm"
      if [ -f "$litellm_bin" ]; then
        ln -sf "$litellm_bin" "$BIN_DIR/litellm"
        printf "litellm: installed and linked to %s\n" "$BIN_DIR/litellm"
      else
        printf "litellm installed but not found in PATH — you may need to add pip's bin dir to PATH\n"
      fi
    fi
  else
    printf "No Python >= 3.10 found.\n"
    printf "Install one of:\n"
    printf "  brew install python@3.13\n"
    printf "  brew install uv   (then uvx handles litellm automatically)\n"
  fi
fi

printf "\nRun 'cc-gateway add <name>' to get started.\n"
