#!/bin/sh
# Shared functions for cc-gateway. Sourced by cc-gateway and tests.

CONFIG_DIR="${HOME}/.cc-gateway"
CONFIG_FILE="${CONFIG_DIR}/config.yaml"
BIN_DIR="${HOME}/.local/bin"

init_config() {
  mkdir -p "$CONFIG_DIR"
  if [ ! -f "$CONFIG_FILE" ]; then
    printf 'providers:\n' > "$CONFIG_FILE"
  fi
}

parse_providers() {
  # Emits: name|base_url|api_key  (one line per provider)
  awk '
    /^providers:/ { in_p=1; next }
    in_p && /^  [^ #]/ {
      sub(/:[ \t]*$/, ""); sub(/^  /, "")
      current = $0; base = ""; key = ""
      next
    }
    in_p && /^    base_url:/ {
      sub(/^    base_url:[ \t]*/, "")
      base = $0; next
    }
    in_p && /^    api_key:/ {
      sub(/^    api_key:[ \t]*/, "")
      key = $0
      if (current != "") print current "|" base "|" key
      next
    }
  ' "$CONFIG_FILE"
}

cmd_add() {
  name="${1:-}"
  if [ -z "$name" ]; then
    printf 'Usage: cc-gateway add <name>\n' >&2
    exit 1
  fi

  printf 'base_url: '
  read -r base_url
  printf 'api_key: '
  read -r api_key

  # Append provider block to config
  cat >> "$CONFIG_FILE" <<EOF
  ${name}:
    base_url: ${base_url}
    api_key: ${api_key}
EOF

  printf "Added provider '%s'. Run 'cc-gateway apply' to generate the wrapper.\n" "$name"
}
