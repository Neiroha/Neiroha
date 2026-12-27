# Neiroha 实施清单

只列未完成的任务，完成或过时后直接删除。已完成的工作与历次验收记录见 Git 历史（`git log -p -- assets/todo/todo.md`，清理前的完整版本为 `e7c6a84`）。使用方法及兼容性见 [开发说明](../docs/streaming-and-roles-zh.md)。代码已实现、有本地检查的项不在此列；云端效果和实机验收单列，不能由假服务测试替代。

## 下一版

- [ ] [Issue #19](https://github.com/Neiroha/Neiroha/issues/19) 听感确认：Azure 多语言音色已改为按文本选择朗读语言（`azure_ssml.dart`）。用 Whisper 与 Gemini 自动评判时，新旧 SSML 的中文口音评分差异落在噪声内，同一句多次评分在 3–5 之间浮动。需要试听 `en-US-AndrewMultilingualNeural` 读中英混排句，确认后关闭 issue。预设音色角色在界面上没有语言输入框，只能通过 MCP `prompt_lang` 设置完整区域代码（如 `zh-TW`），视需要再补。
- [ ] 关闭 #13 / #14 / #16 / #17：修复均已发布并回复，报告人一周以上未回（需指挥官授权）。
- [ ] Gemini 4 Live：目录已加入 `gemini-4-live` 与 `gemini-4-live-translate`，标为 preview。2026-12-08 实测时，同一个 AI Studio key 连 3.8 Live 正常，连两个新模型都被服务端以 1008（terms of use）关闭，v1alpha 也一样。账号可用后改为默认，3.8 Live 及 extended-thinking 标为弃用并以 `gemini-4-live` 替代，再评估是否开放 `thinkingLevel`。官方弃用表中 3.8 Live 尚无停用日期。
- [ ] 流式文本（`openai_text_stream.dart`）未处理内联 `<think>`。整段与工具调用路径已去掉，MiniMax-M3 流式实测时没有出现，暂不改。

## 待决策

- [ ] 带处理链的任务入队时按整段估算 token 判断有无额度，以免占住并发槽挡住交互试听；代价是每日额度将尽时首句可能被推迟。若要改为按首句判断，需同时处理占槽问题。在 `dev` 上实测后再定。

## 实机与真实服务验收

- [ ] **2027-01-06 前**：OpenAI 停用现有 Speech 模型。已有停用横幅、服务商概览与语音合成页的停用提示、列表标签，以及一键迁移到 `gpt-realtime-2.1-mini`（桌面与 Web）。需实机确认横幅、提示、迁移对话框、角色模型栏提示的布局，以及迁移后的试听效果。以「OpenAI 兼容」适配器直连 api.openai.com 的角色没有就地替代，只提示改用官方连接。
- [ ] **2027-01-06 前**：Web 已通过 WebSocket 子协议直连 Realtime（v0.6.2，本地假服务器验证过握手与 PCM 回放）；需用真实 OpenAI 凭据验证两个模型的预设音色、首声、正常结束与中途取消，以及 Gemini Live 网页直连。
- [ ] 小说与角色：输出区按钮在窄设置栏的布局、逐章导出的文件命名；角色「音色」页的种子输入框与随机按钮；用真实 CosyVoice 克隆音色验证同种子前后句音色一致。
- [ ] 界面：浅色模式下有数据的时间轴与段落卡片；角色聊天设置面板、重播与 Gemini Live 真实连接；AI 能力页、服务商分页与检查器标签；服务商编辑页各标签、能力检测、LLM 账号发现与卡片式添加；窗口拖动、各页紧凑布局、处理链编辑与试听；桌面与 Web 的播放循环、下载对话框及窄窗口播放条。
- [ ] Web：用各服务商的真实凭据验证首声、跨源直连和中途取消（通用兼容网关目前整段生成）；浏览器下载落盘与移动端播放；麦克风录音与角色聊天语音会话；大工程下 IndexedDB 文件系统的加载耗时与配额提示；Safari / Firefox 的解码与 OPFS。
- [ ] macOS：实际麦克风、媒体按键、Dock 行为；Developer ID 签名、公证及下载包的 Gatekeeper 验证。完整走查：导入 → 分角 → 播放 → 恢复、中文带空格路径、FFmpeg 导出、断网取消、蓝牙 / 睡眠、本地 API / MCP。
- [ ] MiMo 账号充值后实测 `mimo-v2.5-asr`（上次因余额不足返回 402）。

## 后续开发

- [ ] M2：`provider_connections` / `provider_voices` 取代 `TtsProviders` / `ModelBindings`，密钥改存钥匙串。见 [Provider 重构方案](../docs/provider-redesign-zh.md)。
- [ ] 让 Irodori / GPT-SoVITS / RVC 服务端实际提供 `.well-known/neiroha-capabilities` v2 声明（当前均 404）。
- [ ] Realtime 偶尔把标点读出来（实测一次读出 “comma”）。单词级多读低于阈值不报告，需要时可对标点词单独检测。

## 分角色 AI 质量

评测方法与样本见 [内置 skill 与评测标准](../skills/novel-role-assign/EVALUATION.md) 与 `scripts/tests/fixtures/role_followup/README.md`。

- [ ] 匿名 / 群体回退：仙侠组三轮人物严格命中少 5、类别少 2。当前提示会把无提示的台下评论拆成「第一 / 第二嘲讽者」，原文未必支持这个人数。不得只为迎合金标改名，需要外部留出样本和策略实验。
- [ ] 匿名个体、全体同声与归属不明分别纳入验证：两句无署名对白仍可能各自被建成一个以台词内容命名的人物。用同一批固定输入单独比较 Reviewer，以排除上游归属变化的影响。
- [ ] 批次 Reviewer 的净收益仍待提升：基线改对 / 改坏为 1 / 2（净 -1），候选为 1 / 1（净 0）。不能把总体提升归功于 Reviewer，也不取消人工校对。
- [ ] 保留当前角色 ID，同时为有明确正文证据的揭晓别名提供审阅提案。候选在福尔摩斯样本的三轮规划里都认出了新别名，但沿用已有角色时写入逻辑跳过了更新。锁定与已有角色资料须继续保护。
- [ ] 独立外部盲测、整本多章节的身份稳定性及更多真实用户意图。现有样本为开发者编写的评测数据，不能作为所有题材的泛化保证。
