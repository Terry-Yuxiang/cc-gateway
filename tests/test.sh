#!/bin/sh
set -e

PASS=0
FAIL=0

assert_eq() {
  desc="$1"; expected="$2"; actual="$3"
  if [ "$expected" = "$actual" ]; then
    printf '  PASS: %s\n' "$desc"
    PASS=$((PASS + 1))
  else
    printf '  FAIL: %s\n' "$desc"
    printf '    expected: %s\n' "$expected"
    printf '    actual:   %s\n' "$actual"
    FAIL=$((FAIL + 1))
  fi
}

assert_file_exists() {
  desc="$1"; file="$2"
  if [ -f "$file" ]; then
    printf '  PASS: %s\n' "$desc"
    PASS=$((PASS + 1))
  else
    printf '  FAIL: %s (file not found: %s)\n' "$desc" "$file"
    FAIL=$((FAIL + 1))
  fi
}

assert_file_not_exists() {
  desc="$1"; file="$2"
  if [ ! -f "$file" ]; then
    printf '  PASS: %s\n' "$desc"
    PASS=$((PASS + 1))
  else
    printf '  FAIL: %s (file should not exist: %s)\n' "$desc" "$file"
    FAIL=$((FAIL + 1))
  fi
}

# Use a temp dir to avoid touching real config
TEST_HOME="$(mktemp -d)"
export HOME="$TEST_HOME"

# Source the functions we want to test (skip the case dispatch)
. "$(dirname "$0")/../cc-gateway-lib.sh"

printf '%s\n' '--- config init ---'
rm -rf "$TEST_HOME/.cc-gateway"
init_config
assert_file_exists "creates config dir" "$TEST_HOME/.cc-gateway/config.yaml"
actual="$(head -1 "$TEST_HOME/.cc-gateway/config.yaml")"
assert_eq "config file has providers key" "providers:" "$actual"

printf '%s\n' '--- config parser ---'
cat > "$TEST_HOME/.cc-gateway/config.yaml" <<'YAML'
providers:
  w:
    base_url: https://openai-proxy.com
    api_key: sk-abc
  g:
    base_url: https://glm-proxy.com
    api_key: glm-xyz
YAML

result="$(parse_providers)"
assert_eq "parses first provider" "w|https://openai-proxy.com|sk-abc" "$(echo "$result" | grep '^w|')"
assert_eq "parses second provider" "g|https://glm-proxy.com|glm-xyz" "$(echo "$result" | grep '^g|')"

printf '%s\n' '--- cmd_add ---'
printf 'providers:\n' > "$TEST_HOME/.cc-gateway/config.yaml"

# Simulate non-interactive: pipe the answers
printf 'https://openai-proxy.com\nsk-abc\n' | cmd_add "w"

result="$(parse_providers)"
assert_eq "add writes provider" "w|https://openai-proxy.com|sk-abc" "$(echo "$result" | grep '^w|')"

printf '%s\n' '--- cmd_apply ---'
mkdir -p "$TEST_HOME/.local/bin"
cat > "$TEST_HOME/.cc-gateway/config.yaml" <<'YAML'
providers:
  w:
    base_url: https://openai-proxy.com
    api_key: sk-abc
YAML

cmd_apply

wrapper="$TEST_HOME/.local/bin/claude-w"
assert_file_exists "creates wrapper script" "$wrapper"

content="$(cat "$wrapper")"
assert_eq "wrapper sets BASE_URL" \
  "  ANTHROPIC_BASE_URL=\"https://openai-proxy.com\" \\" \
  "$(echo "$content" | grep 'ANTHROPIC_BASE_URL')"
assert_eq "wrapper is executable" "ok" "$([ -x "$wrapper" ] && echo ok || echo no)"

printf '%s\n' '--- cmd_list ---'
cat > "$TEST_HOME/.cc-gateway/config.yaml" <<'YAML'
providers:
  w:
    base_url: https://openai-proxy.com
    api_key: sk-abc
YAML

output="$(cmd_list)"
assert_eq "list shows provider name" "ok" "$(echo "$output" | grep -q 'claude-w' && echo ok || echo no)"
assert_eq "list shows base_url" "ok" "$(echo "$output" | grep -q 'openai-proxy.com' && echo ok || echo no)"

printf '%s\n' '--- cmd_remove ---'
cat > "$TEST_HOME/.cc-gateway/config.yaml" <<'YAML'
providers:
  w:
    base_url: https://openai-proxy.com
    api_key: sk-abc
  g:
    base_url: https://glm-proxy.com
    api_key: glm-xyz
YAML
touch "$TEST_HOME/.local/bin/claude-w"

cmd_remove "w"

result="$(parse_providers)"
assert_eq "removes provider from config" "" "$(echo "$result" | grep '^w|')"
assert_eq "keeps other provider" "g|https://glm-proxy.com|glm-xyz" "$(echo "$result" | grep '^g|')"
assert_file_not_exists "deletes wrapper" "$TEST_HOME/.local/bin/claude-w"

summary() {
  printf '\n'
  printf 'Results: %s passed, %s failed\n' "$PASS" "$FAIL"
  [ "$FAIL" -eq 0 ]
}

cleanup() {
  summary
  rm -rf "$TEST_HOME"
}
trap cleanup EXIT
