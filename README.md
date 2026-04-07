# cc-gateway

A lightweight CLI tool that lets you run Claude Code against any LLM provider by switching the command name. Type `claude-g` instead of `claude` to route through Gemini, `claude-w` for OpenAI — with zero change to your workflow or flags.

## How it works

```
claude-g [args...]
    │
    ▼
litellm proxy (localhost, auto-started)
    │
    ▼
Gemini / OpenAI / Mistral / Groq / ...
```

For Anthropic-compatible endpoints, requests are forwarded directly via environment variables. For other providers, a local [litellm](https://github.com/BerriAI/litellm) proxy handles the protocol translation transparently.

## Requirements

- [Claude Code](https://claude.ai/code) installed
- For non-Anthropic providers: `litellm` or `uv` (see [Installation](#installation))

## Installation

```bash
git clone https://github.com/Terry-Yuxiang/cc-gateway
cd cc-gateway
sh install.sh
```

**litellm** is required for providers like Gemini, OpenAI, Mistral, Groq, etc. Install one of:

```bash
pip install 'litellm[proxy]'   # install globally
brew install uv                # uv is used automatically — no manual install needed
```

Make sure `~/.local/bin` is in your `PATH`:

```bash
export PATH="$HOME/.local/bin:$PATH"   # add to ~/.zshrc or ~/.bashrc
```

## Quick start

```bash
# Add a provider
cc-gateway add g

# Provider type:
#   anthropic-compat  any Anthropic-compatible endpoint (default)
#   gemini            Google Gemini
#   openai            OpenAI
#   azure             Azure OpenAI
#   mistral           Mistral AI
#   groq              Groq
#   deepseek          DeepSeek
#   together          Together AI
#   bedrock           AWS Bedrock
#   vertex            Google Vertex AI
#   cohere            Cohere
# type [anthropic-compat]: gemini
# model (e.g. gemini/gemini-2.0-flash): gemini/gemini-flash-latest
# api_key: <your-key>

# Generate the wrapper script
cc-gateway apply

# Use it — litellm starts automatically on first run
claude-g
```

## Config file

Located at `~/.cc-gateway/config.yaml`. Edit directly or via `cc-gateway edit`.

```yaml
providers:
  # Gemini via litellm proxy (auto-started)
  g:
    type: gemini
    model: gemini/gemini-flash-latest
    api_key: <your-gemini-api-key>

  # OpenAI via litellm proxy
  w:
    type: openai
    model: openai/gpt-4o
    api_key: <your-openai-api-key>

  # Any Anthropic-compatible endpoint (direct, no proxy)
  custom:
    base_url: https://your-proxy.com
    api_key: <your-key>
```

## Supported providers

| Type | Example model |
|------|--------------|
| `gemini` | `gemini/gemini-flash-latest` |
| `openai` | `openai/gpt-4o` |
| `azure` | `azure/gpt-4o` |
| `mistral` | `mistral/mistral-large-latest` |
| `groq` | `groq/llama-3.3-70b-versatile` |
| `deepseek` | `deepseek/deepseek-chat` |
| `together` | `together_ai/meta-llama/Llama-3-70b-chat-hf` |
| `bedrock` | `bedrock/anthropic.claude-3-5-sonnet-20241022-v2:0` |
| `vertex` | `vertex_ai/gemini-2.0-flash` |
| `cohere` | `command-r-plus` |
| `anthropic-compat` | — (any endpoint accepting `/v1/messages`) |

## Commands

```
cc-gateway add <name>     Add a provider
cc-gateway apply          Generate wrapper scripts from config
cc-gateway list           List configured providers
cc-gateway remove <name>  Remove a provider and its wrapper
cc-gateway edit           Open config in $EDITOR
cc-gateway stop [name]    Stop litellm proxy (all if no name given)
cc-gateway status         Show provider and proxy status
```

## How the proxy works

When you add a non-`anthropic-compat` provider, `cc-gateway apply` generates:

1. A litellm config at `~/.cc-gateway/litellm-<name>.yaml`
2. A wrapper script at `~/.local/bin/claude-<name>` that:
   - Checks if the litellm proxy is running
   - Starts it automatically if not (takes ~3 seconds on first run)
   - Sets `ANTHROPIC_BASE_URL` and `ANTHROPIC_API_KEY` and execs `claude`

The proxy listens on a deterministic port derived from the provider name (14100–14999), so multiple providers can run simultaneously.

## Tests

```bash
sh tests/test.sh
```
