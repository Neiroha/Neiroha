# Neiroha — 音频 API 参考文档

## 概述

Neiroha 在两个层面上暴露音频 API：

1. **本地 API 服务器** (`lib/server/api_server.dart`) — 一个与 OpenAI 兼容的 HTTP 服务器，通过配置的声音角色代理 TTS 请求，并以活跃音色库（Voice Bank）为作用域
2. **上游适配器层** (`lib/data/ai/`) — 服务商插件与外部 TTS 后端通信的客户端适配器

---

## 1. 本地 API 服务器（Shelf）

内置服务器默认运行在 `127.0.0.1:8976`，可从 **设置 → API Server**
开关。只有在明确需要局域网访问时，才将绑定地址改为 `0.0.0.0`。

### 安全与运行配置

设置页会将本地 API 配置持久化到 `AppSettings`：

| 设置 | 默认值 | 说明 |
|---|---|---|
| 绑定地址 | `127.0.0.1` | 默认仅本机回环访问 |
| 端口 | `8976` | 修改后需要重启服务器 |
| API Key | 空 | 设置后请求需发送 `Authorization: Bearer <key>` 或 `X-API-Key: <key>` |
| CORS origins | 空 | 空值拒绝浏览器跨域访问；`*` 允许任意 origin |
| 限流 | `60` req/min/IP | `0` 表示禁用 |
| 最大请求体 | `1048576` 字节 | `0` 表示不检查声明的 Content-Length |
| API 日志输出 | 关闭 | 仅记录元数据；不会记录请求体和认证头 |

所有合成请求都会进入共享的 `TtsQueueService`，因此 Provider 并发数和
限流规则同时作用于桌面端界面和外部 API 客户端。

### 音色库作为模型

API 以**音色库（Voice Bank）**作为 `model` 的抽象层：
- 激活的音色库记录会在 `/v1/models` 中作为模型出现
- 音色库名称用作 API 请求中的 `model` 值
- `/v1/audio/voices` 和 `/speakers` 列出的声音均限定在激活的音色库范围内

### 已实现的端点

| 方法 | 路径 | 说明 | 状态 |
|---|---|---|---|
| `POST` | `/v1/audio/speech` | 将文本合成为语音 | **已实现** |
| `GET` | `/v1/audio/voices` | 列出激活音色库中的声音（OpenAI 格式） | **已实现** |
| `GET` | `/v1/models` | 将激活的音色库列为模型 | **已实现** |
| `GET` | `/speakers` | 列出激活音色库中的声音（SillyTavern 格式） | **已实现** |
| `GET` | `/health` | 服务器健康检查 | **已实现** |
| `POST` | `/mcp` | 供 AI Agent 使用的 MCP 端点 | **已实现** |
| `POST` / `GET` / `DELETE` | `/v1/jobs…` | 异步合成任务（见下文） | **已实现** |
| `GET` | `/v1/audio/speech/:id` | 按任务 ID 取回音频 | **已实现** |

### `POST /v1/audio/speech`

与 OpenAI 兼容的 TTS 端点。通过名称解析声音（可选地通过 `model` 限定到某个音色库），找到对应的 Provider 和适配器，返回原始音频字节。

**请求体（JSON）：**
```json
{
  "input": "要合成的文本",
  "model": "My Bank",
  "voice": "character_name",
  "speed": 1.0,
  "response_format": "wav"
}
```

| 字段 | 类型 | 是否必填 | 说明 |
|---|---|---|---|
| `input` | string | 是 | 要合成的文本 |
| `voice` | string | 是 | 声音角色名称（匹配 `VoiceAssets.name`） |
| `model` | string | 否 | 音色库名称 — 将声音查找限定在该库的成员范围内 |
| `speed` | number | 否 | 播放速度倍数（默认：1.0） |
| `response_format` | string | 否 | 输出格式提示，传递给上游适配器 |
| `stream` | boolean | 否 | 为 `true` 时以分块 PCM 返回（须配合 `response_format: "pcm"`，详见 [开发说明](streaming-and-roles-zh.md#本地-api-增量-pcm)） |
| `apply_chain` | boolean | 否 | Neiroha 扩展：是否运行角色的处理链（翻译 / 改写 / 变声），默认 `true` |
| `seed` | integer | 否 | Neiroha 扩展：随机种子（0–4294967295），用于 CosyVoice、GPT-SoVITS、Irodori；默认取角色设置的种子 |

**声音解析顺序：**
1. 如果提供了 `model`，则找到该名称的激活音色库，并在其成员中查找声音
2. 回退：在所有声音资产中按名称全局查找

**响应：** 原始音频字节，带有相应的 `Content-Type` 头（`audio/mpeg`、`audio/wav` 等）

**错误响应：**
- `400` — 缺少 `input` 或 `voice` 字段
- `401` — 配置鉴权后缺少或传入了错误的 API Key
- `413` — 请求体超过配置的大小限制
- `429` — 超过按 IP 统计的请求预算
- `404` — 未找到声音角色
- `500` — 未找到 Provider 或上游合成失败

### `GET /v1/audio/voices`

列出所有激活音色库中的声音。每个声音包含其音色库名称作为 `model` 字段。

**响应：**
```json
{
  "voices": [
    {
      "voice_id": "character_name",
      "name": "character_name",
      "description": "...",
      "provider": "OpenAI TTS",
      "model": "My Bank",
      "task_mode": "presetVoice"
    }
  ]
}
```

### `GET /v1/models`

将所有激活的音色库列为 OpenAI 风格的模型对象。

**响应：**
```json
{
  "object": "list",
  "data": [
    { "id": "Default Bank", "object": "model", "owned_by": "neiroha" },
    { "id": "Japanese Voices", "object": "model", "owned_by": "neiroha" }
  ]
}
```

### `GET /speakers`

与 SillyTavern 兼容的说话人列表，限定在激活的音色库范围内。

**响应：**
```json
[
  { "name": "character_name", "voice_id": "asset-uuid", "model": "My Bank" }
]
```

### `GET /health`

简单健康检查。

**响应：**
```json
{
  "status": "ok",
  "host": "127.0.0.1",
  "port": 8976,
  "authRequired": false
}
```

### 异步任务 `/v1/jobs`

请求体与 `POST /v1/audio/speech` 相同（不支持 `stream`）。创建时即解析音色，音色不存在立即返回 404；任务随后经全局 TTS 队列合成，遵守同一服务商限额。任务与音频保存在数据目录 `api_jobs/`，应用重启后仍可查询；重启前未完成的任务标记为 `failed`。保留最近 200 个已完成任务。

| 方法 | 路径 | 说明 |
|---|---|---|
| `POST` | `/v1/jobs` | 创建任务，返回 `202` 与任务对象（`Location` 头指向任务） |
| `GET` | `/v1/jobs?limit=` | 列出任务，最新在前 |
| `GET` | `/v1/jobs/:id` | 任务状态 |
| `DELETE` | `/v1/jobs/:id` | 取消排队 / 运行中的任务；已结束的任务则删除 |
| `POST` | `/v1/jobs/:id/retry` | 已结束的任务以新 attempt 重跑；运行中返回 `409` |
| `GET` | `/v1/jobs/:id/events` | SSE（`event: status`），每次状态变化推送任务对象，结束后关闭 |
| `GET` | `/v1/jobs/:id/audio`、`/v1/audio/speech/:id` | 成功任务的音频；未完成返回 `409` |

任务对象：

```json
{
  "id": "6f0c…",
  "object": "speech.job",
  "status": "succeeded",
  "attempt": 1,
  "input": "你好",
  "voice": "Narrator",
  "created_at": "2026-11-24T08:00:00.000Z",
  "updated_at": "2026-11-24T08:00:02.000Z",
  "result": {"content_type": "audio/wav", "bytes": 96044, "url": "/v1/audio/speech/6f0c…"}
}
```

`status` 取值：`queued`、`running`、`succeeded`、`failed`（附 `error`）、`cancelled`。

### 供 AI Agent 使用的 MCP 端点（`/mcp`）

同一服务器在 `POST /mcp` 上以 Streamable HTTP 方式提供 [Model Context Protocol](https://modelcontextprotocol.io)
（无状态；所有响应均为普通 `application/json`，不使用 SSE 流与会话 ID）。Agent 可借此管理服务商、音色库、参考音频库与语音角色，合成语音，并完整执行视频配音任务（导入字幕 → 分配角色 → 生成 → 导出）。

| 设置 | 默认 | 说明 |
|---|---|---|
| 供 AI Agent 使用的 MCP 服务 | 开启 | 设置 → API 服务器；保存为 `api.mcpEnabled` |
| 启动时自动开启 API 服务 | 关闭 | 应用打开时自动启动 API 与 MCP 服务；保存为 `api.autoStart` |
| 鉴权 | 沿用上方 API Key | 设置 Key 后需携带 `Authorization: Bearer <key>` 或 `X-API-Key` |
| 局域网安全 | — | 绑定非回环地址且未设置 API Key 时，`/mcp` 返回 `403` |
| 浏览器来源 | 拒绝 | 带 `Origin` 头的请求必须命中 CORS 白名单 |

```bash
claude mcp add --transport http neiroha http://127.0.0.1:8976/mcp
```

工具列表与英文文档一致（`get_overview`、`create_provider`、`create_voice_character`、`import_audio_track`、`synthesize_speech`、`import_subtitles`、`update_subtitle_cues`、`generate_video_dub_audio`、`normalize_video_dub_loudness`、`export_video_dub` 等共 35 个）。音量相关：`update_voice_bank` 的 `loudness_target_lufs` 设定语音库基准响度，角色的 `loudness_offset_db` 设定相对偏移（如旁白 `-3`），`create_video_dub_project` 的 `auto_normalize_loudness` 让新生成的片段自动统一音量；`normalize_video_dub_loudness` 统一已有片段并保留原件，`restore: true` 可一键还原。`synthesize_speech` 与视频配音生成默认运行角色处理链，`synthesize_speech` 可用 `apply_chain: false` 关闭。服务商 API Key 通过 MCP 只写不读（`list_providers` 仅返回 `has_api_key`）。配套的英文 Agent 技能见 [`assets/skills/neiroha-dubbing/SKILL.md`](../skills/neiroha-dubbing/SKILL.md)。
---

## 2. 上游适配器层

每个适配器实现 `TtsAdapter` 接口：

```dart
abstract class TtsAdapter {
  Future<TtsResult> synthesize(TtsRequest request);
  Future<bool> healthCheck();
  Future<List<String>> getSpeakers();
  Future<List<ModelInfo>> getModels();
}
```

### 平台可用性

Provider 与媒体能力会按当前运行平台过滤：

| 能力 | Windows | Linux / macOS | Android |
|---|---|---|---|
| 外部 FFmpeg CLI 路径 / PATH 检测 | 是 | 是 | 否 |
| 本地波形提取、裁剪、混音导出 | 是 | 是 | 禁用 |
| Windows SAPI 系统 TTS | 是 | 否 | 否 |
| 麦克风录制参考音频 | 是 | 否（请导入音频文件） | 否 |

新增 Provider 时不会列出当前平台不支持的适配器。若数据库中已有来自
其他平台的记录，则会显示为“当前平台不可用”，不能启用或执行健康检查。

### 2.1 OpenAI 兼容适配器（`openaiCompatible`）

适用于任何暴露标准 OpenAI TTS API 的服务器。

| 操作 | 方法 | 路径 | 状态 |
|---|---|---|---|
| 合成 | `POST` | `/audio/speech` | **已实现** |
| 健康检查 | `GET` | `/models` | **已实现** |
| 列出说话人 | `GET` | `/audio/voices` 然后 `/speakers` | **已实现** |
| 列出模型 | `GET` | `/models` | **已实现** |

**合成请求体：**
```json
{
  "model": "tts-1",
  "input": "text",
  "voice": "alloy",
  "speed": 1.0,
  "response_format": "wav"
}
```

### 2.2 Chat Completions TTS 适配器（`chatCompletionsTts`）

适用于使用 Chat Completions 格式的 TTS Provider（如 MiMo V2 TTS、Qwen 风格音频模型）。

| 操作 | 方法 | 路径 | 状态 |
|---|---|---|---|
| 合成 | `POST` | `/chat/completions` | **已实现** |
| 健康检查 | `GET` | `/models` | **已实现** |
| 列出说话人 | `GET` | `/speakers` | **已实现** |
| 列出模型 | `GET` | `/models` | **已实现** |

**合成请求体：**
```json
{
  "model": "mimo-v2-tts",
  "messages": [
    { "role": "user", "content": "语音指令（可选）" },
    { "role": "assistant", "content": "要合成的文本" }
  ],
  "audio": {
    "format": "wav",
    "voice": "mimo_default"
  }
}
```

**响应解析：** 从 `choices[0].message.audio.data` 提取 base64 音频。

**认证：** 默认使用 `api-key` 头（MiMo 风格），而非 `Authorization: Bearer`。

### 2.3 CosyVoice 原生适配器（`cosyvoice`）

通过原生 JSON API 支持多种合成模式的完整 CosyVoice 功能。

| 操作 | 方法 | 路径 | 状态 |
|---|---|---|---|
| 合成（JSON） | `POST` | `/cosyvoice/speech` | **已实现** |
| 合成（上传） | `POST` | `/cosyvoice/speech/upload` | **已实现** |
| 健康检查 | `GET` | `/health` | **已实现** |
| 列出说话人 | `GET` | `/speakers` | **已实现** |
| 列出服务端 profile | `GET` | `/cosyvoice/profiles` | **已实现** |

默认本地 launcher 地址：`http://127.0.0.1:9880`。默认模型名：
`default`。

**JSON 合成（`/cosyvoice/speech`）：**
```json
{
  "text": "要合成的文本",
  "speed": 1.0,
  "response_format": "wav",
  "mode": "zero_shot",
  "profile": "speaker_name",
  "prompt_audio_path": "D:/voices/demo.wav",
  "prompt_text": "参考文本",
  "instruct_text": "用温柔平静的语气朗读"
}
```

**合成模式说明：**
| 模式 | 说明 | 必填字段 |
|---|---|---|
| `zero_shot` | 声音克隆 | `prompt_audio_path`/`prompt_audio` + `prompt_text` |
| `cross_lingual` | 精细控制 | `prompt_audio_path`/`prompt_audio` |
| `instruct` | 指令模式 | `prompt_audio_path`/`prompt_audio` + `instruct_text` |

**Multipart 上传（`/cosyvoice/speech/upload`）：**
用于上传本地参考音频文件。字段以 `multipart/form-data` 发送：
- `text`、`mode`、`speed`、`response_format`
- `prompt_audio` — 参考音频文件
- `prompt_text`（zero_shot 必填）、`prompt_lang`、`instruct_text`（instruct 必填）

> **重要：** multipart 路径不会发送 `profile`。服务端
> `build_runtime_char_config` 会把 `profile` 当成已注册角色名严格查找，
> 未注册名称会导致 400 “未找到角色”。上传音频时，上传文件本身已经完整
> 定义了参考声音；只有 JSON 路径在不上传音频时才使用 `profile`。

### 2.4 GPT-SoVITS 适配器（`gptSovits`）

适用于 Neiroha GPT-SoVITS 本地启动器，支持已训练说话人 profile 和参考音频克隆模式。

| 操作 | 方法 | 路径 | 状态 |
|---|---|---|---|
| 已训练说话人合成 | `POST` | `/v1/audio/speech` | **已实现** |
| 克隆合成 | `POST` | `/api/gpt-sovits/clone` | **已实现** |
| 健康检查 | `GET` | `/health` | **已实现** |
| 列出 voice-set 模型 | `GET` | `/v1/models` | **已实现** |
| 列出说话人 | `GET` | `/api/gpt-sovits/voices`、`/v1/audio/voices`、`/speakers` | **已实现** |

默认本地 launcher 地址：`http://127.0.0.1:9880`。OpenAI 兼容接口里的
`model` 是 Neiroha voice set，例如 `default`；底层 GPT/SoVITS 权重作为
model preset 由原生 Admin/API 管理。

**克隆请求体：**
```json
{
  "input": "要合成的文本",
  "speaker": "clone",
  "text_lang": "zh",
  "ref_audio_path": "/path/to/ref.wav",
  "prompt_text": "参考文本",
  "prompt_lang": "zh",
  "speed": 1.0,
  "response_format": "wav",
  "text_split_method": "cut5",
  "batch_size": 1
}
```

### 2.5 Azure 语音服务适配器（`azureTts`）

Microsoft Azure 认知服务文本转语音 REST API。免费层每月 50 万字符。

| 操作 | 方法 | 路径 | 状态 |
|---|---|---|---|
| 合成 | `POST` | `/cognitiveservices/v1` | **已实现** |
| 健康检查 | `GET` | `/cognitiveservices/voices/list` | **已实现** |
| 列出说话人 | `GET` | `/cognitiveservices/voices/list` | **已实现** |
| 列出模型 | `GET` | `/cognitiveservices/voices/list` | **已实现**（返回语音区域设置） |

**配置：**
- Base URL：`https://{region}.tts.speech.microsoft.com`（如 `eastus`、`westus2`、`southeastasia`）
  - 也接受裸区域名（`eastus`）或认知服务管理端点（`*.api.cognitive.microsoft.com`），自动标准化
- API Key：Azure 订阅密钥（设置为 `Ocp-Apim-Subscription-Key` 头）

**合成：** 使用 SSML 格式，包含语音名称、韵律速率和文本。支持输出格式：wav（默认）、mp3、opus/ogg、pcm。

**语言：** SSML 的 `xml:lang` 取音色自身的区域（`zh-CN-XiaoxiaoNeural` → `zh-CN`）。多语言音色（名称含 `Multilingual` 或 `:Dragon`）会按文本选择朗读语言：含假名用 `ja-JP`，含谚文用 `ko-KR`，含汉字用 `zh-CN`（角色语言为 `ja` 时用 `ja-JP`，为 `yue` 时用 `zh-HK`）；与音色区域不同时，再在 `<voice>` 内包一层 `<lang xml:lang="…">`。角色的语言字段（`textLang`，否则 `prompt_lang`）若填写完整区域代码（如 `zh-TW`、`fr-CA`），则始终以它为准；`en`、`fr` 等短代码只在文本不含中日韩文字时生效。普通音色不受影响。

### 2.6 Windows 系统 TTS 适配器（`systemTts`）

通过 PowerShell 调用内置 Windows SAPI（System.Speech.Synthesis）。零配置 — 适用于任何 Windows 10/11。
该 Provider 只会在 Windows 上 seed 和显示。Android、Apple 与 Linux 的系统
TTS 后端在真正实现原生平台适配器前保持隐藏。

| 操作 | 方法 | 路径 | 状态 |
|---|---|---|---|
| 合成 | PowerShell `SpeechSynthesizer` | — | **已实现** |
| 健康检查 | PowerShell 程序集加载 | — | **已实现** |
| 列出说话人 | PowerShell `GetInstalledVoices()` | — | **已实现** |

**配置：** 无需 base URL 或 API Key。通过 `presetVoiceName` 选择语音（匹配已安装的 SAPI 语音名称）。速度从 0.5–2.0 范围映射到 SAPI 的 -10..10 速率刻度。输出始终为 WAV。

### 2.7 Google Gemini TTS（`geminiTts`）

- Gemini 3.8 及更新模型走 `POST /v1beta/interactions`；2.5 / 3.1 预览模型仍走 `POST /v1beta/models/{model}:generateContent`。`/interactions` 返回 404 时自动回退。
- 模型：`gemini-3.8-flash-tts`（默认）、`gemini-3.8-flash-lite-tts`、`gemini-3.1-flash-tts-preview`、`gemini-2.5-flash-preview-tts`、`gemini-2.5-pro-preview-tts`。
- 音色：30 个预置音色 + `GET /v1beta/voices` 扩展音色库。Interactions 模式下文本逐字朗读，角色指令作为 `speech_metadata.style` 发送。

### 2.8 ElevenLabs（`elevenLabs`）

- 合成：`POST /v1/text-to-speech/{voice_id}?output_format=mp3_44100_128`，请求头 `xi-api-key`。
- 模型：`eleven_v4`（默认）、`eleven_v4_turbo`、`eleven_v3`、`eleven_multilingual_v2`、`eleven_flash_v2_5`、`eleven_flash_v2`；音色列表 `GET /v2/voices`，显示为 `名称 [voice_id]`。
- 克隆：`POST /v1/voices/add`（multipart），在账号上生成可复用音色。v3 / v4 模型会把指令转为音频标签（如 `[whispers]`）。

### 2.9 MiniMax Speech（`minimaxTts`）

- 合成：`POST /v1/t2a_v2`（音频以 hex 返回），`Authorization: Bearer`；国内账号使用 `https://api.minimaxi.com`。
- 模型：`speech-2.8-hd`（默认）、`speech-2.8-turbo`、`speech-2.6-hd/turbo`、`speech-02-hd/turbo`；音色列表 `POST /v1/get_voice`。
- 指令若为 `happy / sad / angry / fearful / disgusted / surprised / calm / fluent / whisper` 之一，则作为 `voice_setting.emotion` 发送。
- 克隆：`/v1/files/upload`（`purpose=voice_clone`）→ `/v1/voice_clone`。7 天未使用的克隆音色会被上游删除。

### 2.10 IndexTTS 2.5 WebUI（`indexTts`）

Neiroha 暂未发布 IndexTTS 一键包，本适配器对接社区一键整合包启动的官方 Gradio WebUI（如 `opc-run/tts-index-tts-bundle` 的 `start-webui.bat`，默认 `http://127.0.0.1:7860`），调用其 `/gen_single` 接口：

`GET /gradio_api/info` → `POST /gradio_api/upload` → `POST /gradio_api/call/gen_single` → `GET /gradio_api/call/gen_single/{event_id}`（SSE）→ `GET /gradio_api/file={path}`。

- 自动兼容无 `/gradio_api` 前缀的 Gradio 4。参数按名称填充，未知采样参数保留 WebUI 默认值。
- 角色每次都基于参考音频零样本克隆；`modelName` 存放输出语言（`auto`、`ZH`、`EN`、`JA`、`AR`、`ES`）。
- 语速映射为 2.5 的 `duration_factor`（`1 / speed`）；仅当 WebUI 开启实验性情感文本模式时，指令才作为情感描述发送。
### 2.11 OpenAI 官方（`openaiTts`）

对接 OpenAI 官方 TTS 模型（`https://api.openai.com/v1`，`Authorization: Bearer` 标准 API Key）。自建的兼容服务请用 `openaiCompatible`。模型 ID 决定调用方式：

| 模型 | 调用方式 | 说明 |
|---|---|---|
| `gpt-realtime-2.1-mini`（默认） | Realtime API WebSocket | OpenAI 官方推荐的 Speech API 替代品 |
| `gpt-realtime-2.1` | Realtime API WebSocket | 更大的 Realtime 模型 |
| `gpt-4o-mini-tts`、`gpt-4o-mini-tts-2025-12-15` | `POST /audio/speech` | OpenAI 将于 **2027-01-06** 下线 |
| `tts-1`、`tts-1-hd` | `POST /audio/speech` | **2027-01-06** 下线；不支持 `instructions`，音色较少 |

- Realtime：依次发送 `session.update`（仅音频输出、24 kHz `audio/pcm`、`turn_detection: null`、音色，以及要求逐字朗读的 instructions）、`conversation.item.create`（文本作为 `input_text`）、`response.create`；收集 `response.output_audio.delta` 直到 `response.done`，返回 WAV。角色指令作为演绎方式追加；语速限制在 0.25–1.5。
- Speech API：发送 `{model, input, voice, instructions?, speed?, response_format}`；输入最多 4096 字符，语速 0.25–4。
- 音色：`marin`、`cedar`（推荐）以及 `alloy`、`ash`、`ballad`、`coral`、`echo`、`sage`、`shimmer`、`verse` 全模型可用；`fable`、`nova`、`onyx` 仅 Speech API；`tts-1` / `tts-1-hd` 支持 `alloy`、`ash`、`coral`、`echo`、`fable`、`nova`、`onyx`、`sage`、`shimmer`。用同意录音创建的自定义音色直接填写其 ID（`voice_…`），以 `{"id": "voice_…"}` 发送；OpenAI 没有列出自定义音色的接口。
---

## 3. 模型管理

支持此功能的 Provider 可以从 API 自动查询可用模型。Provider 编辑器 UI 支持：

- **自动获取（Auto Fetch）** — 查询 `GET /models`（OpenAI / Chat）或语音列表（Azure）以发现可用模型
- **手动添加（Manual Add）** — 用户手动输入模型名称 / ID

对于具有独立模型和语音概念的适配器（`openaiCompatible`、`chatCompletionsTts`），Provider 编辑器会分别显示**模型**和**语音**两个区块，各自支持自动获取和手动添加。

模型/语音存储在 `ModelBindings` 表中，`supportedTaskModes='voice'` 区分语音条目与模型条目，跨会话持久化。

支持的适配器：

| 适配器类型 | 支持模型查询 | 支持语音查询 |
|---|---|---|
| `openaiCompatible` | 是 | 是 |
| `openaiTts` | 是，内置 TTS 模型列表 | 是，内置音色 |
| `chatCompletionsTts` | 是 | 是 |
| `azureTts` | 通过语音列表返回 locale | 是 |
| `systemTts` | 否 | 是，仅 Windows |
| `cosyvoice` | profile | profile |
| `gptSovits` | 通过 `/v1/models` 查询 voice-set 模型 | 是 |
| `geminiTts` | 是，内置 TTS 模型列表 | 是，预置音色 + 音色库 |
| `elevenLabs` | 是，`/v1/models` | 是，`/v2/voices` |
| `minimaxTts` | 是，内置列表 | 是，`/v1/get_voice` |
| `indexTts` | 输出语言 | 否（仅参考音频） |
| `voxcpm2Native` | 是 | 是 |

---

## 4. 尚未实现

### 适配器存根（计划中）

| 适配器类型 | 目标后端 | 备注 |
|---|---|---|
| `qwen3Native` | Qwen3 音频模型 | 原生 Qwen3 TTS API（非 Chat Completions 包装） |

### 缺少的本地服务器端点

| 方法 | 路径 | 说明 | 优先级 |
|---|---|---|---|
| — | — | 当前无（异步任务已实现，见第 1 节） | — |

### 缺少的适配器功能

| 功能 | 说明 | 优先级 |
|---|---|---|
| 声音克隆上传 | 通过本地 API 上传参考音频（而非仅通过 UI） | 中 |
| 批量合成 | 一次请求接受多个输入 | 中 |
| SSML 支持 | 将 SSML 标记传递给支持的适配器 | 低 |
| 发音词典 | 自定义单词发音 | 低 |
