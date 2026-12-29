<p align="center">
  <img src="docs/images/app-icon-navy.png" width="104" alt="TriStatus navy application icon">
</p>

<h1 align="center">TriStatus</h1>
<p align="center"><strong>Battery, network, and volume. One native Mac menu bar icon.</strong></p>
<p align="center">English · <a href="README.zh-CN.md">简体中文</a></p>
<p align="center">
  <a href="https://github.com/thomasalpha1/TriStatus/releases/download/v0.5.0-preview.1/TriStatus-macOS-arm64-preview.dmg"><strong>Download Preview DMG — Apple Silicon</strong></a> ·
  <a href="https://github.com/thomasalpha1/TriStatus/releases/tag/v0.5.0-preview.1">Release notes</a> ·
  <a href="#build-from-source">Build from source</a> ·
  <a href="docs/USER-GUIDE.md">User guide</a> ·
  <a href="https://github.com/thomasalpha1/TriStatus/issues">Report an issue</a>
</p>

TriStatus brings everyday system status into one compact icon and a simple native panel. Check your battery, see your current connection, adjust volume, or switch audio outputs without opening three separate menus.

> **Preview 1 · V0.5 Build15 · Apple Silicon only · macOS 14+ target.** This download is **ad-hoc signed, NOT Developer ID-signed or Apple-notarized**. macOS may block it; Gatekeeper assessment rejects this candidate. It is not a guaranteed one-click install. Read the [installation limits](docs/USER-GUIDE.md#installation) before downloading. Intel and other-Mac installation are not validated.

## The panel

<p align="center"><img src="docs/images/panel-en.png" width="340" alt="Actual TriStatus panel rendered with demonstration battery, Wi-Fi and audio data"></p>

*Actual app views with isolated demonstration data, not live system readings. No personal network or device information is shown. [Settings and Chinese views →](docs/SCREENSHOTS.md)*

## At a glance

| Part | What it shows |
| --- | --- |
| Open battery ring | Real battery level; red at 20% or lower, green while charging above that threshold |
| Center symbol | Wi-Fi, Ethernet, or offline connection state |
| Four curved dots | Volume in four steps; dim when muted or at zero, blue for a reliably identified Bluetooth audio output |

![Program-generated examples of the TriStatus menu bar icon](docs/images/icon-render-preview.png)

*Program-generated icon state examples, not live readings.*

## Everyday controls

- **Battery:** percentage, power source, charging state, and a shortcut to macOS Battery Settings.
- **Network:** Wi-Fi / Ethernet / offline, optional current Wi-Fi name, and Wi-Fi Settings.
- **Volume:** drag the slider, mute/unmute, and choose an available output. Built-in speakers and AirPods have been tested on the development Mac.
- **Native panel:** left-click to open or close; click outside or press Esc to dismiss. Right-click for Settings, About, or Quit.
- **Your language:** English, 简体中文, or Follow System. Local help and a confirmed settings reset are included.

TriStatus stays focused: no Wi-Fi scanning or connection management, passwords, independent Bluetooth manager, telemetry, automatic updates, or launch-at-login service. Scrolling scrolls the panel; it never adjusts volume.

## Download & install

1. [Download the Preview DMG](https://github.com/thomasalpha1/TriStatus/releases/download/v0.5.0-preview.1/TriStatus-macOS-arm64-preview.dmg) (about 2.8 MB); [release details](https://github.com/thomasalpha1/TriStatus/releases/tag/v0.5.0-preview.1) · [SHA-256 checksums](https://github.com/thomasalpha1/TriStatus/releases/download/v0.5.0-preview.1/SHA256SUMS.txt). No Xcode or compiler is needed for this package.
2. Open the DMG and drag the complete `TriStatus.app` to Applications. Quit an existing copy before replacing it.
3. Open from Applications and look in the **menu bar**, not the Dock. No login-at-start service is installed.

**If macOS blocks it:** review [Apple’s official guidance](https://support.apple.com/en-us/102445) and make your own per-app trust decision only if you trust the source. If uncertain, stop. Do not disable Gatekeeper or run quarantine-removal commands. Real downloaded/quarantined installation and another-Mac installation remain untested. [Full guide →](docs/USER-GUIDE.md#installation)

## Requirements

- **Deployment target:** macOS 14 or later.
- **Validated environment:** the development Apple Silicon Mac. Intel, other hardware, and all supported OS versions have not been fully validated.
- **To build:** Xcode with a Swift 6 compiler and Python 3. No third-party dependencies.

## Build from source

```sh
git clone https://github.com/thomasalpha1/TriStatus.git
cd TriStatus
python3 scripts/build.py
open .build/phase4b2/TriStatus.app
```

The script runs automated checks and creates a local ad-hoc-signed app for the current architecture. It does not launch the app, request Location permission, or change system audio. Quit other copies before opening your build.

For local use, move the complete `TriStatus.app` to `/Applications`. Open it from Applications and look in the **menu bar**, not the Dock. TriStatus does not start automatically after a restart. [Installation, update, and uninstall guide →](docs/USER-GUIDE.md#installation)

## Privacy and limitations

The app makes no outbound server requests and has no accounts, telemetry, or update service. Location access is requested only through your explicit Wi-Fi-name action; TriStatus does not collect coordinates or read Wi-Fi passwords. Audio writes happen only in response to user controls. [Privacy details →](docs/PRIVACY.md)

**Known issue:** the Wi-Fi-name prompt can occasionally reappear during use of the same version. The cause is not confirmed; basic connection status remains available. This is not marked fixed. [Known issues and untested environments →](docs/KNOWN-ISSUES.md)

## Documentation

- [User guide & FAQ](docs/USER-GUIDE.md) · [中文说明书](docs/USER-GUIDE.zh-CN.md)
- [Architecture](docs/ARCHITECTURE.md) · [Engineering notes](docs/ENGINEERING.md)
- [Test scope](docs/TESTING.md) · [Changelog](CHANGELOG.md)
- [Contributing](CONTRIBUTING.md) · [Support](SUPPORT.md) · [Security reporting](SECURITY.md)

## Inspiration and acknowledgments

TriStatus was inspired by [Status Trio](https://github.com/lingyired/status-trio). Its menu bar interaction and panel lifecycle approaches were also consulted during development. Thank you to the upstream author for sharing the implementation and experience.

TriStatus is maintained independently with a deliberately smaller scope: battery, current network, and audio controls. Network management stays in macOS System Settings. Status Trio's license is available in its [Apache-2.0 LICENSE](https://github.com/lingyired/status-trio/blob/main/LICENSE).

## Development and license

Developed with AI assistance for implementation, tests, and documentation; product requirements and interaction choices are maintainer-led. Build and test scope are documented rather than implied to cover every Mac.

[MIT License](LICENSE) © 2026 [thomasalpha1](https://github.com/thomasalpha1).

If TriStatus is useful to you, a star or a thoughtful bug report is appreciated.
