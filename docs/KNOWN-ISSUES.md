# Known issues and validation limits

English · [简体中文](KNOWN-ISSUES.zh-CN.md)

## Repeated Wi-Fi-name permission prompt

Same-version use can occasionally return to the Show Wi-Fi Name action and show another Location prompt when clicked. The cause is unconfirmed; it is not marked fixed. Requests are only allowed through explicit user action, and current macOS permission decisions must be respected rather than bypassed with stale cached authorization.

Basic connection state and the Wi-Fi Settings shortcut remain available. Do not reset privacy permissions or supply passwords to troubleshoot this. Reports should include app/OS version, when it occurred and the prompt choices, with private network names removed.

## Not comprehensively tested

Other audio devices, Intel, other macOS versions, multiple displays/scaling, the complete real-device permission-denial flow, non-centered channel balance, long-term energy use and recovery from indefinitely hung drivers remain unverified. Development-Mac speaker/AirPods checks do not cover every device.

No Developer ID-signed or notarized installer has been released. A public source repository does not establish cross-Mac installation or permission-identity compatibility. The deployment target is macOS 14+, not a statement that every target environment passed testing.
