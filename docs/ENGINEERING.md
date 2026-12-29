# Engineering notes

English · [简体中文](ENGINEERING.zh-CN.md) · [Architecture](ARCHITECTURE.md)

These notes describe implemented decisions, not a promise of exhaustive hardware coverage. Product requirements are maintainer-led; implementation, tests, and documentation used AI assistance.

## 1. AirPods volume properties

A device may report channel values while exposing no usable volume on element 0. Treating that as the only possible master property disabled the original AirPods slider. The public CoreAudio path now considers the available control capabilities, including virtual main volume, and uses real readback rather than a successful write request as proof of the resulting state.

Audio controls guard device changes, unsupported properties, channel balance and partial writes. Memory-backed tests cover asymmetric channels and failures without changing a real device. Built-in speakers and AirPods were manually exercised on the development Mac; non-centered channel balance has not been manually validated. See `AudioControls.swift`, `CoreAudioOutput.swift`, and `AudioControlTests.swift` in the source/test directories.

## 2. Stable UI during audio updates

Volume events must not invalidate unrelated Battery/Network content or repeatedly replace the panel's root. Audio/control state is separated from overview state, preserving view identity. Regression checks use synthetic updates and read-only audio to check unrelated view evaluation and host release; earlier real-device flicker reports were resolved in maintainer testing.

Diagnostic file writing is excluded from normal builds, and localization lookup avoids repeated bundle-path resolution. Isolated counters and replay evidence are distinct from physical dragging CPU samples; they do not prove that no rendering work occurs.

## 3. Panel and asynchronous read lifetimes

A single status item anchors an arrowless NSPanel. Temporary mouse monitors exist only while needed, and close/exit paths release them. The app does not request Accessibility for those monitors or install a global keyboard recorder.

SSID reads are scoped to visible UI, an applicable connection and existing permission. Close/revoke clears cached names and stale results are isolated. For synchronous reads, a UI deadline does not mean the system call stopped: a single-flight slot remains occupied until the call returns, preventing unbounded requests.

## Evidence and limits

[Tests](TESTING.md) distinguish memory-backend tests, synthetic GUI checks, real-process sampling and manual hardware feedback. The 24-hour wall-clock test included sleep. None of these results establishes compatibility with every Mac, zero energy use, or the absence of all leaks. The repeat SSID permission prompt remains a [known issue](KNOWN-ISSUES.md).
