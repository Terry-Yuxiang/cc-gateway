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

assert_contains() {
  desc="$1"; needle="$2"; haystack="$3"
  if printf '%s' "$haystack" | grep -qF "$needle"; then
    printf '  PASS: %s\n' "$desc"
    PASS=$((PASS + 1))
  else
    printf '  FAIL: %s (expected to find: %s)\n' "$desc" "$needle"
    printf '    in: %s\n' "$haystack"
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

printf '%s\n' '--- config parser (anthropic-compat, old format) ---'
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
assert_eq "parses first provider (type)" \
  "w|anthropic-compat|https://openai-proxy.com|sk-abc" \
  "$(echo "$result" | grep '^w|')"
assert_eq "parses second provider (type)" \
  "g|anthropic-compat|https://glm-proxy.com|glm-xyz" \
  "$(echo "$result" | grep '^g|')"

printf '%s\n' '--- config parser (litellm format) ---'
cat > "$TEST_HOME/.cc-gateway/config.yaml" <<'YAML'
providers:
  g:
    type: gemini
    model: gemini/gemini-2.0-flash
    api_key: AIza-test
  w:
    type: openai
    model: openai/gpt-4o
    api_key: sk-openai-test
YAML

result="$(parse_providers)"
assert_eq "parses gemini provider" \
  "g|gemini|gemini/gemini-2.0-flash|AIza-test" \
  "$(echo "$result" | grep '^g|')"
assert_eq "parses openai provider" \
  "w|openai|openai/gpt-4o|sk-openai-test" \
  "$(echo "$result" | grep '^w|')"

printf '%s\n' '--- port_for_name ---'
port_g="$(port_for_name g)"
port_w="$(port_for_name w)"
assert_eq "port in range (g)" "ok" "$([ "$port_g" -ge 14100 ] && [ "$port_g" -le 14999 ] && echo ok || echo no)"
assert_eq "port in range (w)" "ok" "$([ "$port_w" -ge 14100 ] && [ "$port_w" -le 14999 ] && echo ok || echo no)"
assert_eq "different names get different ports" "ok" "$([ "$port_g" -ne "$port_w" ] && echo ok || echo no)"
assert_eq "same name always same port" "$port_g" "$(port_for_name g)"

printf '%s\n' '--- cmd_add (anthropic-compat, default) ---'
printf 'providers:\n' > "$TEST_HOME/.cc-gateway/config.yaml"

# Empty type selection = default = anthropic-compat
printf '\nhttps://openai-proxy.com\nsk-abc\n' | cmd_add "w"

result="$(parse_providers)"
assert_eq "add writes anthropic-compat provider" \
  "w|anthropic-compat|https://openai-proxy.com|sk-abc" \
  "$(echo "$result" | grep '^w|')"

printf '%s\n' '--- cmd_add (litellm provider) ---'
printf 'providers:\n' > "$TEST_HOME/.cc-gateway/config.yaml"

printf 'gemini\ngemini/gemini-2.0-flash\nAIza-test\n' | cmd_add "g"

result="$(parse_providers)"
assert_eq "add writes gemini provider" \
  "g|gemini|gemini/gemini-2.0-flash|AIza-test" \
  "$(echo "$result" | grep '^g|')"

printf '%s\n' '--- cmd_apply (anthropic-compat) ---'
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

printf '%s\n' '--- cmd_apply (litellm proxy) ---'
mkdir -p "$TEST_HOME/.local/bin"
cat > "$TEST_HOME/.cc-gateway/config.yaml" <<'YAML'
providers:
  g:
    type: gemini
    model: gemini/gemini-2.0-flash
    api_key: AIza-test
YAML

cmd_apply

wrapper="$TEST_HOME/.local/bin/claude-g"
assert_file_exists "creates litellm wrapper" "$wrapper"
content="$(cat "$wrapper")"
assert_contains "wrapper has port" "LITELLM_PORT=" "$content"
assert_contains "wrapper auto-starts litellm" "_start_litellm" "$content"
assert_contains "wrapper sets proxy BASE_URL" "localhost:" "$content"
assert_eq "wrapper is executable" "ok" "$([ -x "$wrapper" ] && echo ok || echo no)"

litellm_cfg="$TEST_HOME/.cc-gateway/litellm-g.yaml"
assert_file_exists "creates litellm config" "$litellm_cfg"
litellm_content="$(cat "$litellm_cfg")"
assert_contains "litellm config has model" "gemini/gemini-2.0-flash" "$litellm_content"
assert_contains "litellm config has api_key" "AIza-test" "$litellm_content"
assert_contains "litellm config has wildcard" '"*"' "$litellm_content"

printf '%s\n' '--- cmd_list ---'
cat > "$TEST_HOME/.cc-gateway/config.yaml" <<'YAML'
providers:
  w:
    base_url: https://openai-proxy.com
    api_key: sk-abc
  g:
    type: gemini
    model: gemini/gemini-2.0-flash
    api_key: AIza-test
YAML

output="$(cmd_list)"
assert_eq "list shows w command" "ok" "$(echo "$output" | grep -q 'claude-w' && echo ok || echo no)"
assert_eq "list shows g command" "ok" "$(echo "$output" | grep -q 'claude-g' && echo ok || echo no)"
assert_eq "list shows base_url" "ok" "$(echo "$output" | grep -q 'openai-proxy.com' && echo ok || echo no)"
assert_eq "list shows model" "ok" "$(echo "$output" | grep -q 'gemini/gemini-2.0-flash' && echo ok || echo no)"

printf '%s\n' '--- cmd_remove ---'
cat > "$TEST_HOME/.cc-gateway/config.yaml" <<'YAML'
providers:
  w:
    base_url: https://openai-proxy.com
    api_key: sk-abc
  g:
    type: gemini
    model: gemini/gemini-2.0-flash
    api_key: AIza-test
YAML
touch "$TEST_HOME/.local/bin/claude-w"

cmd_remove "w"

result="$(parse_providers)"
assert_eq "removes provider from config" "" "$(echo "$result" | grep '^w|')"
assert_eq "keeps other provider" \
  "g|gemini|gemini/gemini-2.0-flash|AIza-test" \
  "$(echo "$result" | grep '^g|')"
assert_file_not_exists "deletes wrapper" "$TEST_HOME/.local/bin/claude-w"

printf '%s\n' '--- cmd_remove (litellm provider cleans up config) ---'
cat > "$TEST_HOME/.cc-gateway/config.yaml" <<'YAML'
providers:
  g:
    type: gemini
    model: gemini/gemini-2.0-flash
    api_key: AIza-test
YAML
# Create fake litellm config to verify it gets removed
touch "$(litellm_config_path g)"

cmd_remove "g"

assert_file_not_exists "removes litellm config" "$(litellm_config_path g)"
result="$(parse_providers)"
assert_eq "removes provider from config" "" "$(echo "$result" | grep '^g|')"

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
