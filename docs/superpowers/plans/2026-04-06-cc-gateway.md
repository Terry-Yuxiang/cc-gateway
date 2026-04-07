# cc-gateway Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a pure shell script CLI (`cc-gateway`) that manages per-provider config and generates `claude-w` / `claude-g` style wrapper scripts so users can switch LLM backends by changing only the command name.

**Architecture:** A single `cc-gateway` shell script handles all subcommands (`add`, `apply`, `list`, `remove`, `edit`). It reads/writes `~/.cc-gateway/config.yaml` (simple 3-level YAML parsed with `awk`) and generates executable shell wrappers in `~/.local/bin/`. An `install.sh` copies the CLI into place.

**Tech Stack:** POSIX sh, awk, standard Unix tools (no external dependencies)

---

## File Structure

```
~/projects/cc-gateway/
├── cc-gateway          # main CLI — all subcommands in one script
├── install.sh          # copies cc-gateway to ~/.local/bin/
├── tests/
│   └── test.sh         # assertion-based shell tests
└── docs/
    └── superpowers/
        ├── specs/2026-04-06-cc-gateway-design.md
        └── plans/2026-04-06-cc-gateway.md
```

Runtime (not in repo):
```
~/.cc-gateway/config.yaml    # user config
~/.local/bin/cc-gateway      # installed CLI
~/.local/bin/claude-w        # generated wrappers
~/.local/bin/claude-g
```

---

## Task 1: Project scaffold + test harness

**Files:**
- Create: `cc-gateway`
- Create: `tests/test.sh`

- [ ] **Step 1: Create the main script with shebang and usage**

Create `cc-gateway`:
```sh
#!/bin/sh
set -e

CONFIG_DIR="$HOME/.cc-gateway"
CONFIG_FILE="$CONFIG_DIR/config.yaml"
BIN_DIR="$HOME/.local/bin"

usage() {
  cat <<EOF
cc-gateway — Claude Code provider switcher

Usage:
  cc-gateway add <name>     Add a provider (prompts for url + key)
  cc-gateway apply          Generate wrapper scripts from config
  cc-gateway list           List configured providers
  cc-gateway remove <name>  Remove a provider and its wrapper
  cc-gateway edit           Open config in \$EDITOR
EOF
}

case "${1:-}" in
  add)     cmd_add "$2" ;;
  apply)   cmd_apply ;;
  list)    cmd_list ;;
  remove)  cmd_remove "$2" ;;
  edit)    cmd_edit ;;
  *)       usage ;;
esac
```

- [ ] **Step 2: Create test harness**

Create `tests/test.sh`:
```sh
#!/bin/sh
set -e

PASS=0
FAIL=0

assert_eq() {
  desc="$1"; expected="$2"; actual="$3"
  if [ "$expected" = "$actual" ]; then
    echo "  PASS: $desc"
    PASS=$((PASS + 1))
  else
    echo "  FAIL: $desc"
    echo "    expected: $expected"
    echo "    actual:   $actual"
    FAIL=$((FAIL + 1))
  fi
}

assert_file_exists() {
  desc="$1"; file="$2"
  if [ -f "$file" ]; then
    echo "  PASS: $desc"
    PASS=$((PASS + 1))
  else
    echo "  FAIL: $desc (file not found: $file)"
    FAIL=$((FAIL + 1))
  fi
}

assert_file_not_exists() {
  desc="$1"; file="$2"
  if [ ! -f "$file" ]; then
    echo "  PASS: $desc"
    PASS=$((PASS + 1))
  else
    echo "  FAIL: $desc (file should not exist: $file)"
    FAIL=$((FAIL + 1))
  fi
}

# Use a temp dir to avoid touching real config
TEST_HOME="$(mktemp -d)"
export HOME="$TEST_HOME"

# Source the functions we want to test (skip the case dispatch)
. "$(dirname "$0")/../cc-gateway-lib.sh"

summary() {
  echo ""
  echo "Results: $PASS passed, $FAIL failed"
  [ "$FAIL" -eq 0 ]
}

trap summary EXIT
```

- [ ] **Step 3: Make scripts executable**

```bash
chmod +x cc-gateway tests/test.sh
```

- [ ] **Step 4: Commit scaffold**

```bash
git add cc-gateway tests/test.sh
git commit -m "feat: add project scaffold and test harness"
```

---

## Task 2: Config initialization

**Files:**
- Create: `cc-gateway-lib.sh` (shared functions, sourced by cc-gateway and tests)
- Modify: `cc-gateway` (source the lib)
- Modify: `tests/test.sh`

The testable logic lives in `cc-gateway-lib.sh`. `cc-gateway` sources it and handles the CLI dispatch.

- [ ] **Step 1: Write failing test for config init**

Add to `tests/test.sh` after the sourcing line:
```sh
echo "--- config init ---"
rm -rf "$TEST_HOME/.cc-gateway"
init_config
assert_file_exists "creates config dir" "$TEST_HOME/.cc-gateway/config.yaml"
actual="$(cat "$TEST_HOME/.cc-gateway/config.yaml")"
assert_eq "config file has providers key" "providers:" "$actual"
```

- [ ] **Step 2: Run test — expect failure**

```bash
sh tests/test.sh
```
Expected: FAIL (cc-gateway-lib.sh doesn't exist yet)

- [ ] **Step 3: Implement `init_config` in cc-gateway-lib.sh**

Create `cc-gateway-lib.sh`:
```sh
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
```

- [ ] **Step 4: Update cc-gateway to source the lib**

Replace the constants block in `cc-gateway` with:
```sh
#!/bin/sh
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
. "$SCRIPT_DIR/cc-gateway-lib.sh"

usage() {
  cat <<EOF
cc-gateway — Claude Code provider switcher

Usage:
  cc-gateway add <name>     Add a provider (prompts for url + key)
  cc-gateway apply          Generate wrapper scripts from config
  cc-gateway list           List configured providers
  cc-gateway remove <name>  Remove a provider and its wrapper
  cc-gateway edit           Open config in \$EDITOR
EOF
}

init_config

case "${1:-}" in
  add)     cmd_add "${2:-}" ;;
  apply)   cmd_apply ;;
  list)    cmd_list ;;
  remove)  cmd_remove "${2:-}" ;;
  edit)    cmd_edit ;;
  *)       usage ;;
esac
```

- [ ] **Step 5: Update test.sh to source lib correctly**

In `tests/test.sh`, replace the source line:
```sh
. "$(dirname "$0")/../cc-gateway-lib.sh"
```

- [ ] **Step 6: Run test — expect pass**

```bash
sh tests/test.sh
```
Expected: `PASS: creates config dir`, `PASS: config file has providers key`

- [ ] **Step 7: Commit**

```bash
git add cc-gateway cc-gateway-lib.sh tests/test.sh
git commit -m "feat: add config initialization"
```

---

## Task 3: Config parser

**Files:**
- Modify: `cc-gateway-lib.sh`
- Modify: `tests/test.sh`

The parser reads `~/.cc-gateway/config.yaml` and emits `name|base_url|api_key` lines.

Config format being parsed:
```yaml
providers:
  w:
    base_url: https://openai-proxy.com
    api_key: sk-abc
  g:
    base_url: https://glm-proxy.com
    api_key: glm-xyz
```

- [ ] **Step 1: Write failing test for parser**

Add to `tests/test.sh`:
```sh
echo "--- config parser ---"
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
```

- [ ] **Step 2: Run test — expect failure**

```bash
sh tests/test.sh
```
Expected: FAIL (`parse_providers` not defined)

- [ ] **Step 3: Implement `parse_providers` in cc-gateway-lib.sh**

Add to `cc-gateway-lib.sh`:
```sh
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
```

- [ ] **Step 4: Run test — expect pass**

```bash
sh tests/test.sh
```
Expected: all parser tests pass

- [ ] **Step 5: Commit**

```bash
git add cc-gateway-lib.sh tests/test.sh
git commit -m "feat: add config parser"
```

---

## Task 4: `cc-gateway add`

**Files:**
- Modify: `cc-gateway-lib.sh`
- Modify: `tests/test.sh`

- [ ] **Step 1: Write failing test**

Add to `tests/test.sh`:
```sh
echo "--- cmd_add ---"
printf 'providers:\n' > "$TEST_HOME/.cc-gateway/config.yaml"

# Simulate non-interactive: pipe the answers
printf 'https://openai-proxy.com\nsk-abc\n' | cmd_add "w"

result="$(parse_providers)"
assert_eq "add writes provider" "w|https://openai-proxy.com|sk-abc" "$(echo "$result" | grep '^w|')"
```

- [ ] **Step 2: Run test — expect failure**

```bash
sh tests/test.sh
```
Expected: FAIL (`cmd_add` not defined)

- [ ] **Step 3: Implement `cmd_add` in cc-gateway-lib.sh**

Add to `cc-gateway-lib.sh`:
```sh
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
```

- [ ] **Step 4: Run test — expect pass**

```bash
sh tests/test.sh
```
Expected: `PASS: add writes provider`

- [ ] **Step 5: Commit**

```bash
git add cc-gateway-lib.sh tests/test.sh
git commit -m "feat: add cmd_add"
```

---

## Task 5: `cc-gateway apply`

**Files:**
- Modify: `cc-gateway-lib.sh`
- Modify: `tests/test.sh`

- [ ] **Step 1: Write failing test**

Add to `tests/test.sh`:
```sh
echo "--- cmd_apply ---"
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
  "$(printf '  ANTHROPIC_BASE_URL="https://openai-proxy.com" \\')" \
  "$(echo "$content" | grep 'ANTHROPIC_BASE_URL')"
assert_eq "wrapper is executable" "ok" "$([ -x "$wrapper" ] && echo ok || echo no)"
```

- [ ] **Step 2: Run test — expect failure**

```bash
sh tests/test.sh
```
Expected: FAIL (`cmd_apply` not defined)

- [ ] **Step 3: Implement `cmd_apply` in cc-gateway-lib.sh**

Add to `cc-gateway-lib.sh`:
```sh
cmd_apply() {
  mkdir -p "$BIN_DIR"

  parse_providers | while IFS='|' read -r name base_url api_key; do
    wrapper="$BIN_DIR/claude-$name"
    cat > "$wrapper" <<EOF
#!/bin/sh
# generated by cc-gateway — do not edit manually
exec env \\
  ANTHROPIC_BASE_URL="${base_url}" \\
  ANTHROPIC_API_KEY="${api_key}" \\
  claude "\$@"
EOF
    chmod +x "$wrapper"
    printf "Generated: %s/claude-%s\n" "$BIN_DIR" "$name"
  done
}
```

- [ ] **Step 4: Run test — expect pass**

```bash
sh tests/test.sh
```
Expected: all apply tests pass

- [ ] **Step 5: Commit**

```bash
git add cc-gateway-lib.sh tests/test.sh
git commit -m "feat: add cmd_apply"
```

---

## Task 6: `cc-gateway list`

**Files:**
- Modify: `cc-gateway-lib.sh`
- Modify: `tests/test.sh`

- [ ] **Step 1: Write failing test**

Add to `tests/test.sh`:
```sh
echo "--- cmd_list ---"
cat > "$TEST_HOME/.cc-gateway/config.yaml" <<'YAML'
providers:
  w:
    base_url: https://openai-proxy.com
    api_key: sk-abc
YAML

output="$(cmd_list)"
assert_eq "list shows provider name" "ok" "$(echo "$output" | grep -q 'claude-w' && echo ok || echo no)"
assert_eq "list shows base_url" "ok" "$(echo "$output" | grep -q 'openai-proxy.com' && echo ok || echo no)"
```

- [ ] **Step 2: Run test — expect failure**

```bash
sh tests/test.sh
```
Expected: FAIL

- [ ] **Step 3: Implement `cmd_list` in cc-gateway-lib.sh**

Add to `cc-gateway-lib.sh`:
```sh
cmd_list() {
  providers="$(parse_providers)"
  if [ -z "$providers" ]; then
    printf 'No providers configured. Run: cc-gateway add <name>\n'
    return
  fi

  printf '%-12s %-40s %s\n' "COMMAND" "BASE_URL" "WRAPPER"
  echo "$providers" | while IFS='|' read -r name base_url _; do
    wrapper="$BIN_DIR/claude-$name"
    status="$([ -f "$wrapper" ] && echo "$wrapper" || echo '(not applied)')"
    printf '%-12s %-40s %s\n' "claude-$name" "$base_url" "$status"
  done
}
```

- [ ] **Step 4: Run test — expect pass**

```bash
sh tests/test.sh
```
Expected: all list tests pass

- [ ] **Step 5: Commit**

```bash
git add cc-gateway-lib.sh tests/test.sh
git commit -m "feat: add cmd_list"
```

---

## Task 7: `cc-gateway remove`

**Files:**
- Modify: `cc-gateway-lib.sh`
- Modify: `tests/test.sh`

- [ ] **Step 1: Write failing test**

Add to `tests/test.sh`:
```sh
echo "--- cmd_remove ---"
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
```

- [ ] **Step 2: Run test — expect failure**

```bash
sh tests/test.sh
```
Expected: FAIL

- [ ] **Step 3: Implement `cmd_remove` in cc-gateway-lib.sh**

Add to `cc-gateway-lib.sh`:
```sh
cmd_remove() {
  name="${1:-}"
  if [ -z "$name" ]; then
    printf 'Usage: cc-gateway remove <name>\n' >&2
    exit 1
  fi

  # Remove provider block (3 lines: name:, base_url:, api_key:) from config
  tmp="$(mktemp)"
  awk -v target="  ${name}:" '
    $0 == target { skip=2; next }
    skip > 0 { skip--; next }
    { print }
  ' "$CONFIG_FILE" > "$tmp"
  mv "$tmp" "$CONFIG_FILE"

  # Delete wrapper if it exists
  wrapper="$BIN_DIR/claude-$name"
  if [ -f "$wrapper" ]; then
    rm "$wrapper"
    printf "Removed wrapper: %s\n" "$wrapper"
  fi

  printf "Removed provider '%s'.\n" "$name"
}
```

- [ ] **Step 4: Run test — expect pass**

```bash
sh tests/test.sh
```
Expected: all remove tests pass

- [ ] **Step 5: Commit**

```bash
git add cc-gateway-lib.sh tests/test.sh
git commit -m "feat: add cmd_remove"
```

---

## Task 8: `cc-gateway edit`

**Files:**
- Modify: `cc-gateway-lib.sh`

No automated test (opens interactive editor). Manual verification only.

- [ ] **Step 1: Implement `cmd_edit` in cc-gateway-lib.sh**

Add to `cc-gateway-lib.sh`:
```sh
cmd_edit() {
  editor="${EDITOR:-vi}"
  "$editor" "$CONFIG_FILE"
  printf "Config saved. Run 'cc-gateway apply' to regenerate wrappers.\n"
}
```

- [ ] **Step 2: Manual smoke test**

```bash
EDITOR=cat sh cc-gateway edit
```
Expected: prints the current config.yaml contents and exits cleanly.

- [ ] **Step 3: Commit**

```bash
git add cc-gateway-lib.sh
git commit -m "feat: add cmd_edit"
```

---

## Task 9: `install.sh`

**Files:**
- Create: `install.sh`

- [ ] **Step 1: Create install script**

Create `install.sh`:
```sh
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
```

- [ ] **Step 2: Make executable**

```bash
chmod +x install.sh
```

- [ ] **Step 3: Smoke test install**

```bash
TMPDIR="$(mktemp -d)"
HOME="$TMPDIR" sh install.sh
ls "$TMPDIR/.local/bin/"
```
Expected output: `cc-gateway  cc-gateway-lib.sh`

- [ ] **Step 4: Commit**

```bash
git add install.sh
git commit -m "feat: add install.sh"
```

---

## Task 10: End-to-end smoke test

Manual verification of the full workflow.

- [ ] **Step 1: Install**

```bash
sh install.sh
# ensure ~/.local/bin is in PATH
```

- [ ] **Step 2: Add a test provider**

```bash
cc-gateway add test
# base_url: https://httpbin.org/post
# api_key: test-key-123
```

- [ ] **Step 3: Apply and inspect wrapper**

```bash
cc-gateway apply
cat ~/.local/bin/claude-test
```

Expected output:
```sh
#!/bin/sh
# generated by cc-gateway — do not edit manually
exec env \
  ANTHROPIC_BASE_URL="https://httpbin.org/post" \
  ANTHROPIC_API_KEY="test-key-123" \
  claude "$@"
```

- [ ] **Step 4: List providers**

```bash
cc-gateway list
```
Expected: shows `claude-test`, the URL, and wrapper path.

- [ ] **Step 5: Remove**

```bash
cc-gateway remove test
ls ~/.local/bin/claude-test 2>/dev/null || echo "wrapper removed ok"
```

- [ ] **Step 6: Run full test suite**

```bash
sh tests/test.sh
```
Expected: all tests pass, 0 failures.

- [ ] **Step 7: Final commit**

```bash
git add -A
git commit -m "chore: end-to-end verified"
```
