<div align="center">

<img src="assets/images/neiroha_logo.png" alt="Neiroha Logo" width="150" />

# Neiroha

**AI 音频中间件与配音工作站**

[![语言](https://img.shields.io/badge/语言-Dart%20%2F%20Flutter-0553B1?logo=flutter&logoColor=white)](https://flutter.dev)
[![平台](https://img.shields.io/badge/平台-Windows%20%7C%20macOS%20%7C%20Linux%20%7C%20Android-0078D4)](https://flutter.dev)
[![版本](https://img.shields.io/github/v/release/Neiroha/Neiroha?label=%E7%89%88%E6%9C%AC)](https://github.com/Neiroha/Neiroha/releases)
[![许可证：MIT](https://img.shields.io/badge/许可证-MIT-green)](LICENSE)
[![GitHub stars](https://img.shields.io/github/stars/Neiroha/Neiroha?style=social)](https://github.com/Neiroha/Neiroha/stargazers)

[English](README.md) · [中文](README_zh.md) · [Wiki](https://neiroha.github.io/) · [API](assets/docs/api-zh.md)

</div>

---

## 一个面向 AI 语音生产的工作台

Neiroha 是一个 Flutter 应用，面向需要大量角色音色、多种 TTS 引擎、长文本生成和配音项目的创作者。它的目标不是再做一个简单的输入框，而是把零散脚本、Web UI、文件夹和本地推理服务整理成一个可持续使用的工作流。

它把本地推理封装、云端语音 API、音色克隆、可复用角色、语音库、长文本旁白、对话生成、视频配音和本地 OpenAI 兼容 API 放进同一个操作界面。

## 为什么用它

| 强项 | 能解决什么 |
|---|---|
| **多引擎统一管理** | 在一个应用里使用 OpenAI TTS（官方与兼容服务）、Azure Speech、Gemini TTS、GPT-SoVITS、CosyVoice、VoxCPM2、MiMo 风格 Chat TTS 和 Windows SAPI等 |
| **把参数变成角色** | 把服务商、模型、音色、语速、参考音频、提示文本、风格指令保存成可复用的语音角色 |
| **用语音库组织项目** | 一整套角色可以在脚本、小说、对话、视频配音和外部 API 调用之间复用。 |
| **为长任务设计** | 支持生成队列、音频缓存、小说预取、失败检查、任务监控和本地 GPU 后端的限流控制。 |
| **音量统一** | 把逐句生成的音频调整到相同的感知响度，按角色设置偏移（例如旁白压低一些），并可随时还原原始音频。 |
| **也能作为中间件** | 将当前激活的语音库暴露为本地 OpenAI 兼容 TTS API，让编辑器、Agent、脚本和外部工具直接调用。 |

## 功能亮点

流式 Quick TTS、小说角色校对与自动分析、动态模型目录及 macOS 支持，见[使用与开发说明](assets/docs/streaming-and-roles-zh.md)。

### 服务商中枢

连接云端与本地 TTS 后端，拉取模型和音色，执行健康检查，设置并发与速率限制，把后端细节从创作流程里拆出去。

<div align="center">
  <img src="assets/images/screenshot_providers.png" alt="服务商管理界面" width="900" />
</div>

### 语音角色与语音库

把后端参数封装成可命名、可复用的角色。每个角色可以携带服务商、模型/音色、语速、参考音频、提示文本、风格指令、音量偏移和头像。语音库则负责把一整组角色带进不同项目，并设定整组角色的基准响度。


<div align="center">
  <img src="assets/images/screenshot_overview.png" alt="语音角色与语音库" width="900" />
</div>

### 界面语言与设置

未指定语言时，Neiroha 会按设备的语言偏好选择中文或英文。打开 **设置 → 通用 → 语言** 可以固定一种语言，也可随时改回「跟随系统」。内置示例会随界面切换，自己改写的标题和正文保持原样。窄屏可在顶部切换设置分类，返回时会恢复各分类的滚动位置。

### 查找项目

对话配音、长文本朗读、小说阅读和视频配音共用项目列表。按 `⌘+F` 或 `Ctrl+F` 搜索项目名和卡片预览，例如脚本片段或视频文件名。按 `Enter` 打开第一项，按 `Esc` 清空搜索。可按时间或名称排序，也可切换紧凑列表。返回时会恢复该模块的搜索、排序、视图和滚动位置。

### 对话配音

在项目中点 **导入剧本**，粘贴文本或选择 UTF-8 编码的 TXT。每个非空行是一句台词，可以混用以下格式。

```text
小夏：去海边的车是在这里换乘吗？
阿晴: 对，三号站台。
【旁白】远处传来一声汽笛。
```

1. 在预览页**分配音色**。同名且唯一的音色会自动匹配，未署名的台词可统一指定音色。关闭「识别说话人」可保留整行原文。确认追加后，编辑器显示所选音色名，合成不会自动开始。
2. **校对台词**时，按 `⌘+F` 或 `Ctrl+F` 搜索台词或音色，在搜索框按 `Esc` 清除筛选。显示全部台词时可拖动头像排序。改词或换音色后需重新生成，原文件保留。批量换音色也会影响筛选隐藏的台词。删除单句后可撤销。
3. 随时**复制或导出完整剧本**。生成面板顶部的两个按钮会按剧本顺序保留全部台词，包括尚未生成和被筛选隐藏的句子。TXT 每句占一行，标注当前音色，可再次导入。
4. **批量生成**待配音台词，可随时停止或仅重试失败项。连续播放和合并导出共用项目的句间停顿。导出前会提示缺失数量，确认后跳过缺失台词。

桌面端合并音频需要 FFmpeg，可选 WAV、MP3、M4A 或 FLAC。指定文件名后选择文件夹，同名音频自动编号。网页版合并为 WAV。勾选「附带同步字幕和台词」可一并保存 SRT、VTT 和标注音色的 TXT，仅包含实际导出的台词。桌面端会新建文件夹，网页版下载 ZIP。

逐句输入时按 `Enter` 发送，`Shift+Enter` 或 `Ctrl+Enter` 换行。小窗口中可从右上角打开设置和音色列表。

<div align="center">
  <img src="assets/images/screenshot_dialog_tts_zh.png" alt="对话配音界面" width="900" />
</div>

### 长文本朗读

拆分长脚本、分配角色、批量生成旁白，并在生成完成后合并导出音频。分段支持拖拽排序、拆分、合并、插入、编辑和多选批量操作；生成可随时停止或只重试失败段，删除可撤销。合并导出会在段间加入停顿、在每处拼接加上短淡入淡出；编辑器可全程用键盘操作（方向键、空格、回车、F2、Delete、Ctrl+S）。

<div align="center">
  <img src="assets/images/screenshot_phase_tts.png" alt="Phase TTS 界面" width="900" />
</div>

### 小说阅读

- 按 `⌘+F` 或 `Ctrl+F` 查找本章或全书正文。用 `F3` 或 `⌘/Ctrl+G` 跳到下一处，加 `Shift` 反向查找。查阅完可跳回原处。暂停朗读后，横滑、左右方向键或 `Page Up` 和 `Page Down` 都能跨章翻页。
- 按 `⌘+D` 或 `Ctrl+D` 在当前位置添加或编辑书签。书签跟随具体文字，换字号、重新分页或拆分章节后仍可定位。打开「书签 → 书签文件」可将筛选结果导出为 TXT 阅读笔记，按需附上摘录。
- **备份书签**生成的 JSON 含备注和所标段落的完整正文。恢复前可预览新增、重复和无法定位的数量。仅合并能定位的新书签，保留当前进度。失去定位的备注可手动移到现有段落。

<div align="center">
  <img src="assets/images/screenshot_novel_reader_zh.png" alt="小说阅读中高亮的正文搜索结果和书签" width="900" />
</div>

### 转写翻译与字幕校对

1. **导入或粘贴** SRT、VTT、LRC 或 TXT。多行字幕可将首行作为原文，余下各行作为译文。导入、校对和导出可离线完成。转写或翻译需要另行选择并运行相应的模型。
2. 按 `⌘/Ctrl+F` 搜索原文、译文，或输入 `#7` 定位第七条。可筛选重叠和未译条目，逐条修改、拆分、合并。**修剪重叠**会先列出拟缩短的时间，可取消勾选有意重叠的台词。批量替换、平移和修剪的范围包括筛选隐藏的条目。按 `⌘/Ctrl+Z` 撤销，加 `Shift` 重做。
3. **本机草稿**默认关闭。主动开启后，当前字幕的修改会更新同一份本地副本。重新打开应用后点「本机草稿 → 继续编辑」。打开其他字幕或重新转写会停止自动保存。按 `⌘/Ctrl+S` 可另存双语 JSON，换设备后用「导入字幕」打开。两种草稿都不含媒体和模型配置。
4. 可复制或导出原文、译文或双语字幕。缺少译文时沿用原文。SRT 和 VTT 保留起止时间，LRC 只保留起始时间。**送到视频配音**可新建项目或追加到已有项目，保留原时间码。追加前请留意两组字幕可能重叠。

<div align="center">
  <img src="assets/images/screenshot_subtitle_studio_zh.png" alt="双语字幕编辑器中的重叠提示与未译筛选" width="900" />
</div>

### 视频配音

导入视频和字幕后，可按文字、音色、序号（例如 `#12`）及生成状态筛选。批量换音色、生成、重试和时间同步只作用于当前筛选结果。生成可中途停止。**清空全部**和导出面向整个项目，含隐藏条目。删除后可在提示条上撤销。

在时间轴上选中台词即可预览字幕。导入视频后，点 **CC** 可对照画面校时。窗口较矮时，可用「显示轨道」和「显示预览」切换。拖动底部两端的滑块可放大局部，再点「显示完整时间轴」恢复。移除 V1 视频或关联的 A1 原声时，源文件、字幕和 A3 独立音轨都会保留。

桌面端使用 FFmpeg 混音或输出 MP4，可选择是否混入视频原声、是否附同名 SRT。无声视频也可以配音。导出前会提示缺少的音频，重名时自动编号。网页版支持混合 WAV。导出字幕与分句音频时，桌面端创建新文件夹，网页版下载 ZIP，内含整份 SRT、VTT、时间清单 `manifest.tsv` 和 `tts/` 下可用的配音。

<div align="center">
  <img src="assets/images/screenshot_video_tts.png" alt="Video Dub 界面" width="900" />
</div>

### 音量统一

逐句合成的音频很少处在同一音量，耳语或情绪化的句子可能相差 10 dB 以上。分段 TTS、对话配音、视频配音和小说阅读都可以把音频统一到 EBU R128 目标响度：预设从响亮（-14 LUFS）到 ASMR（-20 LUFS）和广播（-23 LUFS），采用整段增益加峰值限幅，处理前可先查看分析结果。在工程设置中开启「生成后自动统一音量」，新生成的句子会自动对齐目标。原始音频会保留，「还原原始音量」可一键撤销。需要 FFmpeg。

## 本地 API

Neiroha 也可以作为本地 OpenAI 兼容 TTS 服务运行，由当前激活的语音库提供模型和音色。这让它可以作为编辑器、Agent、脚本和其他工具的语音中间件。同一服务还提供 MCP 端点（`/mcp`），AI Agent 可借此管理服务商、角色、语音库和配音工程，包括音量统一。

完整接口见 [assets/docs/api-zh.md](assets/docs/api-zh.md)。安装、后端默认值、API Key、模型配置和使用教程放在 [Wiki](https://github.com/Neiroha/Neiroha/wiki)。

Neiroha Web 把同一个应用编译为 WebAssembly：全部工作区、音色库、AI 服务，以及通过浏览器 WebSocket 直连的 OpenAI Realtime 与 Gemini Live。工程和生成的音频保存在浏览器里，合并导出、响度统一、裁剪、转写、录音和文件打包无需 FFmpeg。存储页下载的 ZIP 只含音频、导入内容和头像等文件。工程和设置保存在浏览器数据库里，书签与字幕草稿请另行导出。导出视频、系统语音和本机 API/MCP 服务仍在桌面端。见 [Web 构建与使用](assets/docs/web-preview-zh.md)。

## macOS

Release 中提供两个 DMG（macOS 12 及以上）：Apple Silicon（M 系列芯片）Mac 下载 `neiroha-macOS-ARM64-vX.Y.Z.dmg`，Intel Mac 下载 `neiroha-macOS-AMD64-vX.Y.Z.dmg`。不确定是哪种？打开苹果菜单 →「关于本机」，显示「芯片 Apple M…」选 ARM64，显示「处理器 Intel」选 AMD64。打开 DMG，把 **Neiroha** 拖进 **应用程序** 即可。

应用为 ad-hoc 签名、未经公证，首次启动会被 Gatekeeper 拦截。请在 **系统设置 → 隐私与安全性 → 仍要打开** 中放行一次，或执行：

```bash
xattr -dr com.apple.quarantine /Applications/Neiroha.app
```

应用数据位于 `~/Library/Application Support/com.neiroha.neiroha/`。FFmpeg 可用 `brew install ffmpeg` 安装，会自动识别 Homebrew 在 Apple Silicon（`/opt/homebrew/bin`）与 Intel（`/usr/local/bin`）上的路径。macOS 麦克风录制已加入后端、用途说明和输入权限，实际授权及录音效果仍待 Mac 验收。

## 开发

- 使用 Flutter 3.47.7 stable（与 CI 一致），然后运行 `flutter pub get`。
- 修改 Drift 表结构（`lib/data/database/tables.dart`）或 freezed 模型后，运行 `dart run build_runner build`。
- SQLite 结构变更按目标版本添加迁移文件，历史来源及测试方式见[数据库迁移说明](assets/docs/database-migrations-zh.md)。
- 修改 `lib/l10n/app_en.arb` / `app_zh.arb` 后，运行 `flutter gen-l10n`。
- 构建 macOS 需要 Xcode 与 CocoaPods。先 `FLUTTER_XCODE_ARCHS=arm64 flutter build macos --release`（Intel 用 `x86_64`），再运行 `bash scripts/tools/package_macos_dmg.sh Release arm64 dist/Neiroha.dmg`，脚本会把包裁剪为该架构、校验签名并生成 DMG；`bash scripts/tools/smoke_test_macos_dmg.sh dist/Neiroha.dmg arm64` 可启动应用做快速检查。
- 运行 `flutter analyze` 与 `flutter test scripts/tests`。音量统一与合并导出的测试会调用真实的 FFmpeg，`PATH` 中没有 `ffmpeg` 时自动跳过。
- 单元与协议测试在 Windows、macOS、Linux CI 中运行，媒体通道按平台模拟。原生音频测试需显式设置 `NEIROHA_AUDIO_SMOKE=1`；PCM 不依赖 FFmpeg，MP3 编码检查缺少 FFmpeg 时单独跳过，仍需可用的音频输出设备。
- Android 在普通 push/PR 中额外检查能力契约并编译 ARM64 APK；原有 PR/手动的通用与分架构 APK、版本发布 APK 流程继续保留。模拟器/真机验收单列，不由桌面测试代替。
- 真实 API 测试使用跨平台入口：`dart scripts/tools/run_live_tests.dart streaming`（3 项流式播放/取消）、`dart scripts/tools/run_live_tests.dart speech`（整段合成）、`dart scripts/tools/run_live_tests.dart roles`（12 组分角，最多 72 次结构化调用）。从本地 `.env` 读取 key，输出脱敏；可用 `--output` 指定新目录，`roles --replay` 只回放已有捕获，不访问推理服务。详见[开发说明](assets/docs/streaming-and-roles-zh.md)。
- `analysis_options.yaml` 排除了 `build/` 与各平台目录（新版 Flutter 也会自动加入这段配置），避免分析其中生成的插件源码。

## 项目入口

当前进度、Mac 验收步骤和下一阶段开发顺序见 [开发清单](assets/todo/todo.md)。

```text
assets/
  icon/             SVG 标志
  images/           截图与图片
  model_catalog/    模型能力快照及许可证
  docs/             API 与开发文档
  skills/           外部配音、内置小说 agent 的 skill 与评测标准
  todo/             开发清单与 Mac 接续记录
scripts/
  tests/            单元、组件、集成测试和评测样本
  tools/            检查、评测、目录更新与打包工具
```

首版两个 skill：[外部 agent 调用配音](assets/skills/neiroha-dubbing/SKILL.md)、[内置小说分角](assets/skills/novel-role-assign/SKILL.md)。两者各附 `EVALUATION.md`。内置分角 skill 现为七个阶段，版本与 SHA-256 写入分析检查点；规则变化后需重新开始分析。旧的未版本化捕获只用于回归参考。

“设置 → 分角色 AI”支持默认 gpt-6-luna、多个配置、逐阶段提示词编辑、复制新增与一键还原。小说校对和长文本共用；长文本脚本工具栏的“AI 自动分角色”可输入配音意图，预览人物/类别后按角色选音色，应用时保留原文。21 种文本的三轮基线/候选真实测试使用共享 50 美元预算账本，详见[开发说明](assets/docs/streaming-and-roles-zh.md)。

- [Wiki](https://neiroha.github.io/)：安装、后端配置和使用教程。
- [API 文档](assets/docs/api-zh.md)：本地 HTTP 集成说明。
- [Releases](https://github.com/Neiroha/Neiroha/releases)：发布包下载。


## 用户协议与免责声明

本项目可对接包括 CosyVoice、VoxCPM2、GPT-SoVITS 在内的开源及第三方语音能力，并遵循相关上游项目的许可证及使用规范。请在下载、部署或分发相关模型与服务前，阅读并遵守上游项目的官方条款。

用户在创作过程中应确保拥有使用输入文本、参考音频、角色素材及生成内容的合法权利，不得侵犯第三方的版权、肖像权、声音权益、隐私权或其他合法权益。

禁止将本项目用于任何违法、违规、欺骗、滥用、伤害他人或违背公共秩序与善良风俗的用途；如因违规使用导致损失或法律责任，均由用户自行承担。

项目提供的打包版本、脚本及相关资源仅供个人学习与研究使用，未经许可不得用于商业再发行、转售或二次打包牟利。

项目维护者保留依据法律法规、上游项目变化或社区反馈，随时更新、暂停或终止发布、服务、文档与支持的权利。

使用 Neiroha 即视为同意上述协议条款。若您不同意任何条款，请立即停止使用并删除相关文件。

## 项目统计

<div align="center">

<a href="https://star-history.com/#Neiroha/Neiroha&Date">
  <img src="https://api.star-history.com/svg?repos=Neiroha/Neiroha&type=Date" alt="Neiroha Star History" width="620" />
</a>

</div>
