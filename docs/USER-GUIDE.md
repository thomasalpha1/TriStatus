# User guide

English · [简体中文](USER-GUIDE.zh-CN.md) · [Home](../README.md)

## Installation

**Preview 1 — V0.5 Build15:** [download the Apple Silicon DMG](https://github.com/thomasalpha1/TriStatus/releases/download/v0.5.0-preview.1/TriStatus-macOS-arm64-preview.dmg), [release notes](https://github.com/thomasalpha1/TriStatus/releases/tag/v0.5.0-preview.1), [checksums](https://github.com/thomasalpha1/TriStatus/releases/download/v0.5.0-preview.1/SHA256SUMS.txt). There is no Homebrew package to recommend. This is an unnotarized ad-hoc preview, not a Developer ID-signed app. macOS may block it; Gatekeeper assessment rejects this candidate. Intel, other-Mac and downloaded/quarantined installation are not validated.

1. Download the DMG linked above on an Apple Silicon Mac. No compiler is needed. Developers can alternatively use the [source build instructions](../README.md#build-from-source).
2. Quit any running TriStatus copy using its menu bar right-click menu.
3. Open the DMG and drag the complete `TriStatus.app` into Applications. Do not copy just its executable. For a source build, the app is under `.build/phase4b2/`.
4. Open TriStatus from Applications. Look for its combined icon in the **menu bar**; no Dock window is expected.

If macOS blocks the preview, read [Apple’s official guidance](https://support.apple.com/en-us/102445) and decide whether you trust this particular app. Do not disable Gatekeeper or use quarantine-removal commands. If uncertain, stop. Local signature and DMG checks do not establish that downloaded/quarantined installation or another Mac will work.

### Updating the Preview or a local build

Quit the old app, download the intended Preview (or build the source revision), and replace the complete app in Applications. Open only one copy. Source updates are manual; there is no in-app update service. Changes in signing identity can affect system permission recognition; cross-Mac upgrades have not been fully tested.

### After restarting your Mac

Open `/Applications/TriStatus.app` again. TriStatus does not install a login item or auto-start service.

### Uninstalling

Quit TriStatus, then move only `/Applications/TriStatus.app` to Trash. App preferences can remain; there is no privileged helper or login service to remove. Resetting the app is not needed to uninstall. Avoid deleting broad Library folders or changing system audio/network settings.

## Reading the icon

| State | Meaning |
| --- | --- |
| Battery arc | Progress follows actual battery percentage; the bottom opening is intentional |
| Red arc | Battery is at or below 20% |
| Green arc | Charging above 20%; low-battery red takes precedence |
| Wi-Fi / wired / offline center | Current connection type, without external connectivity probes |
| 0 lit volume dots | Muted or zero volume; the inactive dots remain dim |
| 1 / 2 / 3 / 4 lit dots | Volume in (0–25] / (25–50] / (50–75] / (75–100]% bands |
| Blue volume dots | Current output is reliably identified as Bluetooth audio |
| Outlined dots | Volume is unavailable, rather than a fabricated zero |

The panel shows the more precise volume percentage and actual device state. Network status does not guarantee that a website or the Internet is reachable. The app icon in Finder is a fixed brand image, not a live status indicator.

## Opening and closing

- Left-click the menu bar icon to toggle the panel.
- Press Esc, click an ordinary app window, or click another menu bar item to close it.
- Right-click the icon for **Settings**, **About TriStatus**, or **Quit TriStatus**.
- The panel scrolls when needed. Scrolling anywhere, including over the slider, does not adjust volume.

## Battery and network

Battery shows percentage, power source, and charging state reported by macOS. No reliable battery data means unavailable data, not 0%. The Battery header's **Settings** button opens macOS Battery Settings.

Network shows Wi-Fi, Ethernet, or offline. Use **Show Wi-Fi Name** if you want the current SSID; macOS may ask for Location permission. This action is optional. The app never collects coordinates, scans nearby networks, reads saved profiles/passwords, or changes Wi-Fi connections.

Declining permission keeps basic connection status and the Wi-Fi **Settings** shortcut available. Repeated-prompt behavior and the full real-device denial flow have not been comprehensively validated. If the app offers a name-refresh control, it refreshes the current name, not a network scan.

## Audio controls

Drag the slider to change the current output's volume. **Mute** toggles mute when supported. Select an available output to make it the default audio output; this does not pair or connect Bluetooth devices. Use macOS to connect AirPods first.

Controls are disabled when the current device does not expose the necessary readable/writable properties. The app reads state back after writes and updates for external system changes. A device can disappear or reject an operation; do not assume a click guarantees a successful switch. See [known limitations](KNOWN-ISSUES.md).

The Volume header's **Settings** button opens macOS Sound Settings. Automatic tests use a memory backend, not real audio writes.

## Language, reset, and help

Right-click → **Settings** to choose Follow System, 简体中文, or English. Changes apply immediately; unsupported system languages fall back to English. Use **Help…** in Settings for the built-in local guide.

**Reset All Settings…** asks for confirmation and restores the app's language and Bluetooth-dot-color preferences. It does not change system volume, mute, audio output, Wi-Fi, Bluetooth, or privacy permissions. Cancel leaves preferences unchanged. Menu bar artwork has a fixed 24 pt target and scales to fit the system; there is no icon-size or panel-size setting.

## FAQ

**I opened it but cannot find a window.** Look in the menu bar. This is a menu bar app without a Dock icon. Click its status icon to open the panel.

**Why does the Wi-Fi name require Location access?** macOS restricts access to the current SSID. TriStatus uses that permission for the name only, not coordinates. The name is cleared when the panel closes.

**Why am I asked again?** Same-version repeat prompts have been reported. The cause is not confirmed or fixed. Basic network status still works; do not reset system privacy settings just to work around it.

**Why is a slider or mute button disabled?** Some devices expose no controllable volume or mute property. Use the device's controls or macOS Sound Settings. This is not a request for extra permissions.

**Why is the icon missing after a restart?** Open the app from Applications; auto-start is not implemented. Also make sure only one copy is open.

**Where do I report a bug?** Use [Support](../SUPPORT.md), include a minimal reproduction, and remove private network/device names from screenshots. See [Privacy](PRIVACY.md) and [Known issues](KNOWN-ISSUES.md).

## Interface examples / 界面展示

[Actual app views with demonstration data / 使用演示数据的实际界面](SCREENSHOTS.md) · [Preview preparation and limits / 预览包准备与限制](PREVIEW-DISTRIBUTION.md)
