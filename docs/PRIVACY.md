# Privacy

English · [简体中文](PRIVACY.zh-CN.md)

The shipped app has no telemetry, update service, online account or proactive server requests.

Battery and audio access use public system APIs. Volume, mute and default output changes respond only to explicit user controls; the app does not connect/disconnect Bluetooth devices.

macOS restricts current Wi-Fi-name access through Location permission. TriStatus does not request it on launch or merely opening the main panel; the explicit name action may request it. It collects no coordinates, does not scan networks, read saved network profiles/passwords, or change connections. Closing the panel clears the name cache. Normal builds do not write diagnostic files.

GitHub pages, badges or external documentation links are not background network requests by the installed app. No automatic app monitoring is enabled by reading these docs.

Remove network identifiers, private device names, email addresses, machine paths and credentials before submitting issues, logs or screenshots. Raw machine diagnostics are not required. See [known issues](KNOWN-ISSUES.md) for the unresolved repeat permission prompt and [security reporting](../SECURITY.md).
