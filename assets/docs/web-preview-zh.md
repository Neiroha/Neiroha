# Neiroha Web

Web 版由主 Flutter 工程编译为 WebAssembly，界面与桌面版相同，8 个工作区（小说阅读、对话 TTS、角色聊天、长文本 TTS、视频配音、转写与翻译、歌曲工坊、语音素材）和音色库、AI 服务、设置都可以直接使用。数据与生成的音频保存在浏览器里，刷新或重开标签页后仍在。

## 功能对照

| 功能 | Web 上的做法 |
| --- | --- |
| 数据库 | 原版 Drift schema，SQLite 在浏览器内运行，持久层为 OPFS 或共享 IndexedDB |
| 文件 | 音频、导入的文本、参考音频、头像等写入浏览器内的文件系统（IndexedDB `neiroha_files`），路径与桌面数据目录结构一致 |
| 快速试听 | 历史和音频持久保存，可下载或另存为语音素材 |
| 流式播放 | Fetch 逐块读取或解析 SSE 中的 PCM，由 Web Audio 边收边播；小说朗读、预览和语音聊天同样流式 |
| OpenAI Realtime / Gemini Live | 浏览器 WebSocket 直连，`gpt-realtime-2.1` 与 `gpt-realtime-2.1-mini` 可用于朗读、转写、翻译和实时对话 |
| 合并导出 | 纯 Dart 合并为 WAV，支持间隔与淡入淡出；文件夹导出打包为 ZIP 下载 |
| 响度统一 | 按 ITU-R BS.1770-4 测量积分响度，重写为 WAV，增益受峰值上限约束（无限幅器）；保留原始备份 |
| 裁剪 | 浏览器解码、绘制波形并裁剪，结果为 WAV |
| 小说阅读 | 可搜索全书，导出 TXT 笔记或 JSON 书签。把书签恢复到另一个浏览器前，先导入同一本书 |
| 字幕校对 | 可导入双语字幕、修剪重叠、导出 SRT、VTT 或 LRC，也可将字幕直接送到视频配音。按 `⌘/Ctrl+S` 下载双语 JSON 草稿 |
| 视频配音 | 可预览字幕，把配音台词、独立音轨和可选原声混合为 WAV，或下载含字幕、分句音频和时间清单的 ZIP |
| 转写 | 浏览器能播放的音视频格式都可以解码后送去转写 |
| 处理链与逐句变声 | 用浏览器解码器解码压缩音频 |
| 录音 | 浏览器麦克风（需授权） |
| 导入 | 文件选择器把选中的文件复制进浏览器文件系统；导入文件夹改为多选文件 |
| 文件备份 | 设置 → 存储可查看占用，下载包含音频、导入文件和头像的 ZIP，或清理快速试听音频 |

仍只在桌面端可用：导出视频（需要 FFmpeg 封装）、系统语音、本机 HTTP API 与 MCP 服务，以及需要读取本机参考文件的本地克隆（例如 GPT-SoVITS 直接上传本地路径）。参考音频上传给服务端的引擎（CosyVoice、IndexTTS、VoxCPM2、MiniMax、ElevenLabs 等）在 Web 上可用。

## 浏览器存储

- Provider 配置（含用户输入的 API Key）、模型和音色列表、角色、工程与应用偏好保存在浏览器 SQLite 中。
- 字幕的「本机草稿」默认关闭。开启后，同一站点保留一份自动保存的草稿，刷新后从「本机草稿 → 继续编辑」恢复。跨浏览器或换端口前，请先下载 JSON。字幕草稿只保存文字和时间，书签备份还包含所标段落的完整正文。
- 生成的音频与导入的文件保存在浏览器文件系统，写入在短暂延迟后批量落盘，切换标签页或关闭页面时立即写入。临时目录不会保存。
- 数据按浏览器配置和站点来源隔离，清除站点数据会一并清除。站点配额用尽等写入失败时，页面顶部会出现提示条。「下载文件 ZIP」仅备份文件。工程、设置、书签和本机草稿存放在浏览器数据库中。清除站点数据前，请另行导出书签、字幕草稿和需要保留的工程内容。

## OpenAI Realtime 的连接方式

浏览器的 WebSocket 不能设置请求头。Neiroha 按 OpenAI 文档的做法，把 Authorization 密钥放进 `openai-insecure-api-key.<key>` 子协议；其他服务商的密钥请求头改为查询参数，Gemini Live 使用 `?key=`。密钥本来就由用户填写并保存在自己的浏览器里，这样连接不会把它交给第三方，但页面上运行的脚本可以读到它。请只在自己信任的部署上使用，公开演示站点不应预置密钥。

## 目录与构建产物

- 根目录的 `lib/` 是 Flutter 应用源码。Web 从 `lib/main.dart` 启动，浏览器适配位于各自职责对应的 `lib/` 模块（如 `lib/data/storage/browser_fs/`、`lib/data/services/browser_audio/`）。
- 根目录的 `web/` 是 Flutter 的平台入口和静态资源目录。`index.html` 负责加载 Flutter，`sqlite3.wasm` 和 `drift_worker.js` 是准备脚本生成的配套 SQLite 运行时，按锁定的 Drift 版本校验 SHA-256，并由 Git 忽略。
- `web/fonts/` 中的 [Noto Sans SC Regular 2.004](https://github.com/notofonts/noto-cjk/releases/tag/Sans2.004) 和 [SIL Open Font License 1.1](https://github.com/notofonts/noto-cjk/blob/Sans2.004/LICENSE) 由准备脚本下载并校验。字体版权归 Adobe 所有。网页从同一站点异步加载简体中文字体，桌面和移动端不打包。部署时请同时保留字体和许可文件。此字体未覆盖的文字和表情仍可能触发浏览器端的字体回退。
- `build/web/` 是完整的静态部署产物。

## 构建和本机验证

在仓库根目录使用 Flutter 3.47.7 和 Node.js 24 执行下列命令。首次准备 SQLite 和简体中文字体需要联网。之后若资源校验通过，就会复用已有文件。

```sh
flutter pub get
node scripts/tools/prepare_web_assets.mjs
flutter build web --wasm --release --no-web-resources-cdn
node scripts/tools/serve_web_preview.mjs
```

打开 [本机 Neiroha Web](http://127.0.0.1:8080/)。用 `NEIROHA_WEB_PORT` 可调整监听端口。部署时使用 `build/web/` 的完整输出。托管端应为 `.wasm` 返回 `application/wasm`，为 `.mjs` 和 worker 返回 JavaScript MIME 类型。推荐配置 `Cross-Origin-Opener-Policy: same-origin` 和 `Cross-Origin-Embedder-Policy: require-corp`，以支持多线程渲染及 OPFS。详见 [Drift Web](https://drift.simonbinder.eu/platforms/web/) 和 [Flutter Web 部署](https://docs.flutter.dev/deployment/web)。

合成由浏览器直连配置的 Provider。跨源 Provider 需允许 Neiroha 站点的来源、请求方法和认证头（CORS）。使用 HTTPS 托管时，Provider 也应提供浏览器可访问的安全地址（本地引擎同理）。
