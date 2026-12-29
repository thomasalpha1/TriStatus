# Architecture

English · [简体中文](ARCHITECTURE.zh-CN.md)

Swift, SwiftUI and AppKit, without third-party runtime dependencies.

| Component | Responsibility |
| --- | --- |
| AppDelegate / StatusPanel | One status item, anchored arrowless panel, transient mouse monitors and lifecycle cleanup |
| SystemState / PanelOverviewState | Shared battery/network/audio state; audio updates isolated from overview layout |
| SystemReaders / CoreAudioOutput | Public system APIs; unknown data stays unknown rather than becoming zero |
| AudioControls | Explicit user operations, capability/device checks, readback and memory-backend tests |
| WiFiNameState | On-demand Location request, visible-panel reads with permission, single-flight and stale-result isolation |
| AppPreferences / AppStrings | App-only preferences and native English/Chinese resources; reset leaves system settings alone |

A UI timeout or Swift Task cancellation does not terminate a synchronous system call. The single-flight slot remains occupied until that call returns, preventing queued work. No network scanning, connection management, server requests or privileged helper is included.

See [engineering cases](ENGINEERING.md), [privacy](PRIVACY.md), and [tests](TESTING.md).
