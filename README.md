<div align="center">

<img src="assets/images/neiroha_logo.png" alt="Neiroha Logo" width="150" />

# Neiroha

**AI Audio Middleware & Dubbing Workstation**

[![Language](https://img.shields.io/badge/language-Dart%20%2F%20Flutter-0553B1?logo=flutter&logoColor=white)](https://flutter.dev)
[![Platform](https://img.shields.io/badge/platform-Windows%20%7C%20macOS%20%7C%20Linux%20%7C%20Android-0078D4)](https://flutter.dev)
[![Version](https://img.shields.io/github/v/release/Neiroha/Neiroha?label=version)](https://github.com/Neiroha/Neiroha/releases)
[![License: MIT](https://img.shields.io/badge/license-MIT-green)](LICENSE)
[![GitHub stars](https://img.shields.io/github/stars/Neiroha/Neiroha?style=social)](https://github.com/Neiroha/Neiroha/stargazers)

[English](README.md) · [中文](README_zh.md) · [Wiki](https://neiroha.github.io/) · [API](assets/docs/api.md)

</div>

---

## One Workstation For AI Voice Production

Neiroha is a Flutter app for creators who need many character voices, multiple TTS engines, long-form generation, and dubbing projects. It is not just another prompt box; it turns scattered scripts, web UIs, local inference servers, and media folders into a repeatable production workflow.

It brings local inference wrappers, cloud speech APIs, voice cloning, reusable voice characters, voice banks, long-form narration, dialog generation, video dubbing, and a local OpenAI-compatible API into one operator surface.

## Why Use It

| Strength | What it gives you |
|---|---|
| **Multi-engine by design** | Use OpenAI TTS (official and compatible servers), Azure Speech, Gemini TTS, GPT-SoVITS, CosyVoice, VoxCPM2, MiMo-style chat TTS, Windows SAPI, and similar backends from one app. |
| **Characters, not raw params** | Save provider, model, voice, speed, reference audio, prompt text, and style instructions as reusable voice characters. |
| **Voice banks for projects** | Reuse a whole cast across scripts, novels, dialog sessions, video dubbing, and external API calls. |
| **Built for long work** | Queue synthesis, cache generated audio, prefetch novel segments, inspect failures, monitor tasks, and keep local GPU backends under control. |
| **Even loudness** | Bring every generated line to the same perceived loudness, with a per-character offset so a narrator can sit under the cast, and restore the originals at any time. |
| **Works as middleware** | Expose the active voice bank through a local OpenAI-compatible TTS API for editors, agents, scripts, and other tools. |

## Feature Highlights

### Provider Hub

Connect cloud and local TTS backends, fetch available models and voices, run health checks, set concurrency and rate limits, and keep backend details out of the creative flow.

<div align="center">
  <img src="assets/images/screenshot_providers.png" alt="Provider management screen" width="900" />
</div>

### Voice Characters & Voice Banks

Turn backend settings into named, reusable characters. Each character can carry a provider, model or voice, speed, reference audio, prompt text, style instructions, a loudness offset, and an avatar. Voice banks move a whole cast between projects and set the base loudness the cast is normalized to.

<div align="center">
  <img src="assets/images/screenshot_overview.png" alt="Voice characters and voice banks" width="900" />
</div>

### Language and Settings

Neiroha follows your device’s language preferences, with support for Chinese and English. Open **Settings → General → Language** to pick one or return to **System default**. Starter examples follow the display language. Titles and scripts you edited stay as written. On narrow screens, switch sections at the top of Settings. Each section keeps its own scroll position.

### Finding Projects

Dialog TTS, long-form narration, the novel reader and video dubbing share a project browser. Use `⌘+F` or `Ctrl+F` to search names and previews, including script snippets or video filenames. Press `Enter` to open the first result or `Esc` to clear. Sort by name or update time and switch between cards and a compact list. Each workspace remembers its filter, order, layout and scroll position when you return.

### Dialog TTS

Open a project and choose **Import script** to paste text or load a UTF-8 TXT file. Each nonblank line becomes one line of dialogue. You can mix these formats.

```text
Mia: Is this where I change for the coast?
Alex：Platform three.
【Narrator】A whistle sounded in the distance.
```

1. **Assign voices** in the preview. Unique names match automatically. Choose a voice for unlabeled lines or turn off speaker recognition to keep each line intact. Appending uses the selected voice names in the editor. It does not start synthesis.
2. **Edit the script** with `Cmd+F` or `Ctrl+F` to find text or voices. Press `Esc` in the search box to clear filters. Drag an avatar to reorder the full script. Editing text or changing voices requires a new take and keeps the original file. Group voice changes also apply to hidden lines. You can undo a deletion, stop a batch or retry just the failed lines.
3. **Copy or save the full script** from the Generation panel at any time. Both actions include pending and filtered lines in script order. TXT files use one line per take and include the current voice names for reimport.
4. **Generate pending lines** and listen to the result. Sequential playback and export use the same pause between lines. Review any skipped lines before exporting.

Desktop exports use FFmpeg. Choose WAV, MP3, M4A or FLAC, enter a name and select a folder. A number is added if the audio file already exists. The browser exports WAV. Select **Include timed subtitles and script** to save SRT, VTT and a TXT script with voice names for just the exported lines. Desktop saves the bundle to a new folder. The browser downloads one ZIP.

For individual lines, press `Enter` to send. Use `Shift+Enter` or `Ctrl+Enter` for a line break. On narrow screens, open settings and voices from the top right.

<div align="center">
  <img src="assets/images/screenshot_dialog_tts.png" alt="Dialog TTS screen" width="900" />
</div>

### Long-form Narration

Split scripts into segments, assign voices, batch-generate narration, and export merged audio when the takes are ready. Segments can be reordered by drag, split, merged, inserted, edited, and handled in bulk; generation can be stopped or retried for failed lines only, and deletes can be undone. The merged export adds a pause between segments and short fades at every cut, and the editor is fully keyboard-driven (arrows, Space, Enter, F2, Delete, Ctrl+S).

<div align="center">
  <img src="assets/images/screenshot_phase_tts.png" alt="Phase TTS screen" width="900" />
</div>

### Novel Reader

- Press `⌘+F` or `Ctrl+F` to search the current chapter or the book. Use `F3` or `⌘/Ctrl+G` for the next match, add `Shift` to go back, or return to your starting point. With playback stopped, swipe, use the left and right arrows, or press `Page Up` and `Page Down` to turn pages across chapters.
- Use `⌘+D` or `Ctrl+D` to add or edit a bookmark. Bookmarks follow the text through font changes, pagination and chapter splits. Open **Bookmarks → Bookmark files** to export the filtered results as plain text, optionally with excerpts.
- **Back up bookmarks** saves JSON with your notes and the full text of each marked passage. Preview new, duplicate and unmatched entries before restoring. Only new matches are added. Your reading position stays intact. You can reattach notes that have lost their place.

<div align="center">
  <img src="assets/images/screenshot_novel_reader.png" alt="A search result and bookmarks in the novel reader" width="900" />
</div>

### Transcription, Translation and Subtitle Editing

1. **Import or paste** SRT, VTT, LRC or TXT. For multiline captions, optionally treat the first line as the original and the rest as a translation. Import, edit and export offline. Transcription and translation use the models you choose to run.
2. Use `⌘/Ctrl+F` to search either language or type `#7` for the seventh cue. Filter for overlaps or missing translations, edit times, split cues or merge adjacent lines. **Review overlaps** previews earlier end times. Deselect intentional overlaps before applying. Bulk replacement, time shifts and overlap review include filtered-out cues. Press `⌘/Ctrl+Z` to undo or add `Shift` to redo.
3. **Local draft** is opt-in. Once enabled, edits update one copy in the app or browser. Open **Local draft → Resume editing** to pick up later. Loading other subtitles or transcribing new media ends autosave. Press `⌘/Ctrl+S` for a separate bilingual JSON file and reopen it with **Import subtitles**. Neither copy includes media or model settings.
4. Copy or export originals, translations or both. Missing translations fall back to the original. SRT and VTT keep both timestamps. LRC keeps start times only. **Send to Video Dub** creates a project or appends to an existing one. The original timestamps are preserved, so check for overlapping cues when appending.

<div align="center">
  <img src="assets/images/screenshot_subtitle_studio.png" alt="Bilingual subtitle editor showing overlapping and untranslated cues" width="900" />
</div>

### Video Dubbing

Search by cue text, voice or number such as `#12`, and filter by generation status. Voice assignment, generation, retries and timing sync apply to the filtered selection. Stop a batch at any time. **Clear all** and exports include the entire project. Use the undo prompt to recover deleted cues.

Select a cue to preview its text before adding a video. With a video loaded, use **CC** to check the timing on screen. In short windows, switch between the preview and tracks. Drag the handles below the timeline to zoom, then choose **Fit the whole timeline** to reset. Removing V1 or its linked A1 track leaves the source file, subtitles and independent A3 clips intact.

On desktop, use FFmpeg to mix audio or render MP4. Choose whether to include the original soundtrack and a matching SRT file. Silent videos are supported. Review missing audio before exporting. Existing filenames are preserved by adding a number. The browser can mix a WAV. Export captions and individual takes to a new folder on desktop or a ZIP in the browser. Both include full SRT and VTT subtitles, a `manifest.tsv` timing sheet and the available takes in `tts/`.

<div align="center">
  <img src="assets/images/screenshot_video_tts.png" alt="Video Dub screen" width="900" />
</div>

### Consistent Loudness

Lines synthesized one by one rarely come back at the same level; whispered or emotional takes can be 10 dB apart. Every batch project (Phase TTS, Dialog TTS, Video Dub, Novel Reader) can unify its clips to an EBU R128 target: presets from loud (-14 LUFS) to ASMR (-20 LUFS) and broadcast (-23 LUFS), static gain with a peak limiter, and an analysis view before anything changes. Turn on **Normalize after generation** in a project's settings to keep new lines on target automatically. Originals are kept, so **Restore originals** undoes it. Requires FFmpeg.

## Local API

Neiroha can also run as a local OpenAI-compatible TTS service backed by the active voice bank. This makes it useful as a voice middleware layer for editors, agents, scripts, and other tools. The same server exposes an MCP endpoint (`/mcp`) so AI agents can manage providers, characters, voice banks and dubbing projects, including loudness unification.

The full API reference lives in [assets/docs/api.md](assets/docs/api.md). Installation, backend defaults, API keys, model configuration, and workflow guides live in the [Wiki](https://github.com/Neiroha/Neiroha/wiki).

## Web workspace

The Web build compiles the same app to WebAssembly: every workspace, the voice bank, AI services, and OpenAI Realtime or Gemini Live over a browser WebSocket. Projects and generated audio persist in the browser, and merged export, loudness matching, trimming, transcription, recording, and ZIP file backups work without FFmpeg. The storage ZIP contains media and other files. Project data and settings remain in the browser database. Export bookmarks and subtitle drafts separately. Video export, system voices, and the local API/MCP server stay on desktop. See the [Web build and hosting guide](assets/docs/web-preview-zh.md).

## macOS

Releases include two DMGs (macOS 12 or later): `neiroha-macOS-ARM64-vX.Y.Z.dmg` for Apple Silicon (M-series) Macs and `neiroha-macOS-AMD64-vX.Y.Z.dmg` for Intel Macs. Not sure which one? Apple menu → About This Mac: "Chip: Apple M…" means ARM64, "Processor: Intel" means AMD64. Open the DMG and drag **Neiroha** into **Applications**.

The app is ad-hoc signed but not notarized, so Gatekeeper blocks the first launch. Open it once from **System Settings → Privacy & Security → Open Anyway**, or run:

```bash
xattr -dr com.apple.quarantine /Applications/Neiroha.app
```

App data lives in `~/Library/Application Support/com.neiroha.neiroha/`. Install FFmpeg with `brew install ffmpeg`; Homebrew's Apple Silicon (`/opt/homebrew/bin`) and Intel (`/usr/local/bin`) locations are detected automatically. The macOS microphone backend and permissions are implemented; recording still awaits validation on a Mac.

## Development

- Flutter 3.47.7 stable (the version CI uses), then `flutter pub get`.
- After changing the Drift tables (`lib/data/database/tables.dart`) or the freezed models, run `dart run build_runner build`.
- After changing `lib/l10n/app_en.arb` / `app_zh.arb`, run `flutter gen-l10n`.
- macOS builds need Xcode and CocoaPods. `FLUTTER_XCODE_ARCHS=arm64 flutter build macos --release` (or `x86_64`), then `bash scripts/tools/package_macos_dmg.sh Release arm64 dist/Neiroha.dmg` thins the bundle to that architecture, checks the signature and builds the DMG; `bash scripts/tools/smoke_test_macos_dmg.sh dist/Neiroha.dmg arm64` launches it as a quick check.
- `flutter analyze` and `flutter test scripts/tests`. The loudness and merge tests use a real FFmpeg and are skipped when `ffmpeg` is not on `PATH`.
- Unit/protocol tests run in Windows, macOS and Linux CI with mocked media channels. Set `NEIROHA_AUDIO_SMOKE=1` to opt into native playback with an audio output device; PCM needs no FFmpeg, while the MP3 encoding check skips separately if FFmpeg is missing.
- Android capability contracts and an ARM64 APK compile check also run on ordinary pushes/PRs, hosted on Ubuntu. Universal/split APK builds and release APK workflows remain in place; emulator/device acceptance is tracked separately.
- Cross-platform live API launcher: `dart scripts/tools/run_live_tests.dart streaming` (3 playback/cancellation checks), `dart scripts/tools/run_live_tests.dart speech` (complete synthesis), or `dart scripts/tools/run_live_tests.dart roles` (12 role cases, at most 72 structured calls). It reads the local `.env` and redacts output. Use `--output` for a fresh capture directory; `roles --replay` replays existing captures without inference requests.
- `analysis_options.yaml` excludes `build/` and the platform folders (recent Flutter versions add this block automatically), so the generated plugin sources there are not analyzed.

## Project Links

- [Wiki](https://neiroha.github.io/) for installation, backend setup, and usage guides.
- [API Reference](assets/docs/api.md) for local HTTP integration.
- [Releases](https://github.com/Neiroha/Neiroha/releases) for packaged builds.

[Development progress and macOS handoff](assets/todo/todo.md) are tracked with the branch.

Assets are grouped under `assets/todo`, `assets/icon`, `assets/images`, `assets/model_catalog`,
`assets/docs` and `assets/skills`. Tests and developer tools live under
`scripts/tests` and `scripts/tools`; run `flutter test scripts/tests` from the repository root.

The first two skills are [external-agent dubbing](assets/skills/neiroha-dubbing/SKILL.md)
and [internal novel role assignment](assets/skills/novel-role-assign/SKILL.md), each
with an `EVALUATION.md`. The application loads the internal skill's seven stages
and records its version and SHA-256 in checkpoints. A changed skill requires a
new analysis; legacy captures remain explicitly unversioned regression references.

**Settings → Role assignment AI** provides a `gpt-6-luna` default, multiple profiles,
per-stage prompt editing, duplication and one-click restoration. Novel review and
long-text TTS share these profiles. In the long-text script toolbar, **AI role
assignment** takes dubbing intent, previews exact-text roles and lets you choose
voices before applying. The repeated 21-text quality matrix uses a shared USD 50
guard; see the [development notes](assets/docs/streaming-and-roles-zh.md).

## User Agreement & Disclaimer

Neiroha can connect to open-source and third-party speech systems, including CosyVoice, VoxCPM2, and GPT-SoVITS. Please read and follow the licenses, terms, and usage rules of the upstream projects before downloading, deploying, or distributing related model assets and services.

Users are responsible for ensuring they have the legal rights to use all input text, reference audio, character material, and generated output. Do not use Neiroha to infringe copyrights, portrait rights, voice rights, privacy rights, or any other lawful interests of third parties.

Do not use this project for illegal, abusive, deceptive, harmful, or public-order-violating purposes. Any loss or liability caused by improper use is the sole responsibility of the user.

Packaged builds, scripts, and related resources are provided for personal learning and research. Commercial redistribution, resale, or repackaging without permission is not allowed.

The maintainers may update, suspend, or discontinue releases, services, documentation, or support in response to legal requirements, upstream changes, or community feedback.

By using Neiroha, you agree to these terms. If you do not agree with any part of them, stop using the project and delete the related files.

## Project Stats

<div align="center">

<a href="https://star-history.com/#Neiroha/Neiroha&Date">
  <img src="https://api.star-history.com/svg?repos=Neiroha/Neiroha&type=Date" alt="Neiroha Star History" width="620" />
</a>

</div>
