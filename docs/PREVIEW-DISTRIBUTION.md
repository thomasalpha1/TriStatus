# Preview distribution preparation / 预览分发准备

**Published unnotarized prerelease:** [v0.5.0-preview.1](https://github.com/thomasalpha1/TriStatus/releases/tag/v0.5.0-preview.1). [DMG](https://github.com/thomasalpha1/TriStatus/releases/download/v0.5.0-preview.1/TriStatus-macOS-arm64-preview.dmg) · [checksums](https://github.com/thomasalpha1/TriStatus/releases/download/v0.5.0-preview.1/SHA256SUMS.txt).
**已公开的未公证预发布：** V0.5 Build15，Apple Silicon，非 V1.0 正式版。

## Current route / 当前路线

- App V0.5 Build15, arm64 only, macOS 14+ deployment target; not universal or fully verified on every target OS.
- Ad-hoc signature only. No Developer ID identity or Apple notarization.
- Built-in tests passed; staged app signature, DMG checksum, readonly mount and contained executable checks passed.
- Gatekeeper assessment rejects the ad-hoc candidate. This is a real installation limitation, not a passed security assessment.
- Download-with-quarantine installation and another-Mac checks are not yet tested. Local packaging cannot prove those pass.

仅 Apple Silicon，未公证；系统 Gatekeeper 评估实际拒绝该候选，不能宣称即下即用。尚未测试真实下载隔离标记及另一台 Mac 安装。创建 DMG 不会改变这些限制。

## Build a candidate / 生成候选包

```sh
python3 scripts/build.py
python3 scripts/package_preview.py --output .build/release-preview-new
```

Use a fresh output folder each time. Packaging copies only the ordinary app, strips debug information from that copy, re-signs it ad-hoc, checks for personal build paths and creates a compressed DMG. The image contains the app, an Applications link, a bilingual read-first notice and MIT license. SHA256SUMS.txt and BUILD-INFO.json are adjacent to the image. The installed app is not changed. Packaging does not upload or create a Release.

每次使用新的输出目录；仅处理构建 App 的复制品，剥离调试信息后重新 ad-hoc 签名，并核对个人构建路径。DMG 含 App、Applications 链接、中英文提示和 MIT，旁边生成校验和与构建清单。不更改已安装应用，不自动上传。

## Publication checklist / 发布检查

1. Use a clean, committed source revision and record the build and asset SHA-256.
2. Obtain the maintainer’s decision to publish an unnotarized preview with the limitations above.
3. Use a clearly marked prerelease and a concrete RC/preview tag, not a V1.0 stable claim.
4. State architecture, OS target, signing status, known SSID prompts and untested installation branches in the Release and README.
5. Check a real downloaded asset without changing security policy automatically. Never provide commands that disable Gatekeeper or remove quarantine. Users must make their own individual trust decisions; if uncertain, stop installation.
6. Link to the specific preview tag/asset. GitHub latest does not select a prerelease. Add the actual download button only after the asset exists and is verified.

发布前必须确认接受未公证测试版限制；使用真实预发布标签和准确构建清单。无需/不得要求用户全局关闭 Gatekeeper 或用终端移除隔离属性。是否对单个 App 批准信任由用户自行决定；无法确认则停止。不能把本机签名和映像校验当作外部安装通过。

[Apple: safely open apps](https://support.apple.com/en-us/102445) · [Apple notarization requirements](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution) · [GitHub release links](https://docs.github.com/en/repositories/releasing-projects-on-github/linking-to-releases)

Developer ID signing/notarization remains the recommended future route for a smoother mainstream installation experience. It needs separate account/certificate preparation. No App Store, Homebrew submission, automatic updater or paid enrollment is performed by these scripts.

面向更广泛普通用户，后续仍推荐 Developer ID 签名与公证；需另行准备账号证书。本轮脚本不执行付费注册、App Store/Homebrew 提交或自动更新。
