# Contributing

English · [简体中文](CONTRIBUTING.zh-CN.md)

Thank you for helping keep TriStatus small and dependable.

## Before making changes

Check [known issues](docs/KNOWN-ISSUES.md) and existing issues first. Discuss substantial changes before opening a pull request. Bug fixes, documentation corrections, translations, and reproducible compatibility reports are welcome; acceptance is subject to review, not guaranteed.

The product scope is battery, current connection/optional SSID, and audio controls. Wi-Fi scanning, saved-network lists, network connection management, privileged helpers, telemetry, auto-update, and login-at-start are outside the current scope. Do not add dependencies or permissions to work around a problem without discussion.

## Development

Use macOS with Xcode's Swift 6 compiler and Python 3:

```sh
python3 scripts/build.py
```

The script runs regression checks and builds a local ad-hoc app. It does not launch hardware probes. Do not run tests against real volume/mute/default-output settings: use the existing memory or read-only backends. Permission-denial and device-failure tests must not change the developer's privacy settings, Wi-Fi, or Bluetooth state.

Keep changes small. Explain the trigger, resulting behavior, relevant tests, and any untested environment in your PR. Do not claim GUI or hardware validation from compilation alone. See [test scope](docs/TESTING.md) and [architecture](docs/ARCHITECTURE.md).

## Documentation and translations

Keep English and Chinese README/guide content aligned. Do not add a new application language merely by translating its README. Remove SSIDs, BSSIDs, private device names, emails, machine paths, and credentials from example logs and screenshots. Label synthetic state images honestly.

Never commit `.build`, app packages, signing material, private keys, local raw measurements, or private development archives. Preserve attribution and the [MIT license](LICENSE); review any upstream license before introducing third-party material.

Development uses AI assistance. Contributors remain responsible for understanding and checking submitted changes; do not submit unreviewed generated code or fabricated test results.
