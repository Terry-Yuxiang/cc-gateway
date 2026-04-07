# cc-gateway

<div align="center">

**用任意大模型 API，驱动 Claude Code 这个最强 AI 编程 Agent。**

Gemini · OpenAI · Mistral · Groq · DeepSeek · 以及更多

[![GitHub stars](https://img.shields.io/github/stars/Terry-Yuxiang/cc-gateway?style=social)](https://github.com/Terry-Yuxiang/cc-gateway/stargazers)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

[English](README.md)

</div>

---

## 为什么用 cc-gateway？

Claude Code 是目前最强的 AI 编程 Agent。但你不需要 Anthropic 订阅才能用它。

cc-gateway 让你把 Claude Code 接到**任何大模型供应商** —— Gemini、GPT-4o、Groq、DeepSeek、Mistral —— 用你自己的 API Key。工作流零改变，只需把 `claude` 换成 `claude-g`。

```bash
claude-g "帮我重构这个模块"    # Claude Code，由 Gemini 驱动
claude-w "帮我写单元测试"      # 同样的 Agent，由 GPT-4o 驱动
claude                         # 正常的 Anthropic Claude
```

所有功能完整可用 —— 文件编辑、命令执行、多步骤 Agent、所有 Claude Code 工具。

---

## 工作原理

```
claude-g [参数...]
    │
    ▼
litellm 本地代理（首次使用自动启动，约 3 秒）
    │
    ▼
Gemini / OpenAI / Groq / DeepSeek / ...
```

cc-gateway 生成轻量的 shell wrapper，注入 `ANTHROPIC_BASE_URL` 和 `ANTHROPIC_API_KEY`，然后直接 exec 真正的 `claude` 二进制。本地的 [litellm](https://github.com/BerriAI/litellm) 代理透明地处理协议转换，让 Claude Code 的 API 调用到达任何供应商。

---

## 快速开始

```bash
git clone https://github.com/Terry-Yuxiang/cc-gateway
cd cc-gateway
sh install.sh
```

> `install.sh` 会自动检测并安装 `litellm`。

添加一个供应商：

```bash
cc-gateway add g
```

```
Provider type [anthropic-compat]: gemini
model (e.g. gemini/gemini-2.0-flash): gemini/gemini-flash-latest
api_key: <你的 Gemini API Key>
```

```bash
cc-gateway apply   # 生成 wrapper 脚本
claude-g           # 用 Gemini 驱动的 Claude Code
```

搞定。litellm 会在首次使用时自动在后台启动。

---

## 支持的供应商

| 命令 | 供应商 | 免费额度 |
|------|--------|----------|
| `claude-g` | Google Gemini | ✅ 有 |
| `claude-w` | OpenAI | ❌ |
| `claude-d` | DeepSeek | ✅ 有（极便宜） |
| `claude-r` | Groq | ✅ 有 |
| `claude-m` | Mistral | ✅ 有 |
| `claude-b` | AWS Bedrock | — |
| `claude-v` | Google Vertex AI | — |
| `claude-z` | Azure OpenAI | — |
| `claude-c` | Cohere | ✅ 有 |
| `claude-t` | Together AI | ✅ 有 |

命令名由你决定 —— 运行 `cc-gateway add <名称>` 时自己指定后缀。

---

## 命令

```
cc-gateway add <名称>     添加供应商
cc-gateway apply          根据配置生成 wrapper 脚本
cc-gateway list           列出已配置的供应商
cc-gateway remove <名称>  删除供应商及其 wrapper
cc-gateway edit           用 $EDITOR 打开配置文件
cc-gateway stop [名称]    停止 litellm 代理
cc-gateway status         查看代理运行状态
```

---

## 配置文件

`~/.cc-gateway/config.yaml` —— 直接编辑或通过 `cc-gateway edit` 打开。

```yaml
providers:
  g:
    type: gemini
    model: gemini/gemini-flash-latest
    api_key: <你的 Key>

  w:
    type: openai
    model: openai/gpt-4o
    api_key: <你的 Key>

  d:
    type: deepseek
    model: deepseek/deepseek-chat
    api_key: <你的 Key>

  # Anthropic 兼容端点也支持（不需要代理）
  custom:
    base_url: https://your-proxy.com
    api_key: <你的 Key>
```

---

## 环境要求

- 已安装 [Claude Code](https://claude.ai/code) 并在 PATH 中
- Python 3.10+（用于 litellm，`install.sh` 自动安装）
- 或者：`uv`（`brew install uv`），litellm 通过 uvx 零安装运行

---

## Star 趋势

[![Star History Chart](https://api.star-history.com/svg?repos=Terry-Yuxiang/cc-gateway&type=Date)](https://star-history.com/#Terry-Yuxiang/cc-gateway&Date)

---

<div align="center">

如果 cc-gateway 帮你省了钱或解锁了 Claude Code，给个 ⭐ 吧

</div>
