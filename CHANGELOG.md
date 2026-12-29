# Changelog / 变更记录

This file starts with the public source repository. It is not a reconstruction of every private development build.
本记录从公开源码仓库开始，不追溯或虚构全部内部构建历史。

## v0.5.0-preview.1 — V0.5 Build15

- [First downloadable Apple Silicon Preview](https://github.com/thomasalpha1/TriStatus/releases/tag/v0.5.0-preview.1), DMG plus SHA-256 checksums.
- Ad-hoc only; NOT Developer ID-signed or notarized. macOS may block it, and another-Mac/quarantined installation remains untested.
- Exact app source: `a8e2b4d`; the existing verified DMG is published without rebuilding or changing app behavior.
- 中英文下载入口与安装限制已提供。仅 Apple Silicon，部署目标 macOS 14+，非 V1.0 正式版。

## Repository documentation / 仓库文档

- Actual app view previews with isolated demo data; reproducible renderer.
- Reproducible local preview DMG packaging, read-first notice and checksums. The first Preview is now published as noted above.

- Complete English/简体中文 README, user guides and FAQ.
- Bilingual architecture, privacy, known-limitations, test-scope, and engineering notes.
- Contribution, support and security-reporting guidance; bug/documentation issue forms.
- Documentation revisions did not change application behavior, system permissions, or the installed app. Binary Preview publication is recorded above.

## Source preview — V0.5 Build15

Published as source in initial commit `cb95962`; this is not a V1.0 binary release.
首次源码提交为 `cb95962`，不表示已发布 V1.0 安装包。

- Native battery/network/volume icon, open battery arc and four volume dots.
- Arrowless menu bar panel; built-in speaker and AirPods volume/mute/output controls.
- Optional current SSID, system settings shortcuts, English/简体中文, local help and confirmed reset.
- No Wi-Fi scanning, connection management, automatic updates, telemetry, or login item.
- Known repeat Wi-Fi-name permission prompts remain under investigation.
- Follow-up commit `690e36c` records the Status Trio acknowledgment and project scope.
