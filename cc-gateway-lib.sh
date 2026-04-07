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
