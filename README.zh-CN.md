<p align="center">
  <img src="docs/images/app-icon-navy.png" width="104" alt="TriStatus 海军蓝应用图标">
</p>

<h1 align="center">TriStatus</h1>
<p align="center"><strong>电池、网络、音量，一个原生 Mac 菜单栏图标。</strong></p>
<p align="center"><a href="README.md">English</a> · 简体中文</p>
<p align="center">
  <a href="https://github.com/thomasalpha1/TriStatus/releases/download/v0.5.0-preview.1/TriStatus-macOS-arm64-preview.dmg"><strong>下载 Preview DMG — 仅 Apple Silicon</strong></a> ·
  <a href="https://github.com/thomasalpha1/TriStatus/releases/tag/v0.5.0-preview.1">发行说明</a> ·
  <a href="#从源码构建">从源码构建</a> ·
  <a href="docs/USER-GUIDE.zh-CN.md">使用说明书</a> ·
  <a href="https://github.com/thomasalpha1/TriStatus/issues">反馈问题</a>
</p>

TriStatus 将日常需要的系统状态整合到一个紧凑图标与简洁原生面板中：查看电量、了解当前连接、调节音量或切换音频输出，无需分别打开三个菜单。

> **Preview 1 · V0.5 Build15 · 仅 Apple Silicon · 部署目标 macOS 14+。** 下载包采用 **ad-hoc 签名，没有 Developer ID 签名和 Apple 公证**，macOS 可能拦截；该候选的 Gatekeeper 评估实际拒绝，不能保证下载后直接打开。请先阅读[安装限制](docs/USER-GUIDE.zh-CN.md#安装)。Intel 和另一台 Mac 的安装尚未验证。

## 面板展示

<p align="center"><img src="docs/images/panel-zh-CN.png" width="340" alt="实际 TriStatus 面板组件，使用演示电池、网络与音频数据"></p>

*使用实际应用视图和隔离演示数据生成，不代表实时系统读数，不含私人网络或设备信息。[设置与英文展示 →](docs/SCREENSHOTS.md)*

## 一眼读懂图标

| 部分 | 含义 |
| --- | --- |
| 开口电池圆环 | 真实电量；20% 及以下为红色，高于该阈值且充电时为绿色 |
| 中央符号 | Wi-Fi、Ethernet 或离线状态 |
| 底部四个弧形圆点 | 四档非零音量；静音或零音量时变暗，可靠识别为蓝牙音频输出时为蓝色 |

![程序生成的 TriStatus 菜单栏图标示例](docs/images/icon-render-preview.png)

*程序生成的图标状态示意，并非实时系统读数。*

## 日常功能

- **Battery：** 真实百分比、供电、充电状态和系统电池设置入口。
- **Network：** Wi-Fi / Ethernet / 离线、按需显示当前 Wi-Fi 名称和系统 Wi-Fi 设置入口。
- **Volume：** 拖动滑块、静音/恢复、选择可用输出设备。开发机已验证内置扬声器和 AirPods。
- **原生面板：** 左键打开/关闭，点击外部或 Esc 关闭；右键提供 Settings、About 和 Quit。
- **语言与偏好：** 简体中文、English、跟随系统；本地帮助和带确认的重置设置。

保持轻量：不扫描或管理 Wi-Fi、不读取密码、不管理独立蓝牙设备、无遥测、自动更新或登录自启服务。滚轮只滚动面板，不修改音量。

## 下载与安装

1. [下载 Preview DMG](https://github.com/thomasalpha1/TriStatus/releases/download/v0.5.0-preview.1/TriStatus-macOS-arm64-preview.dmg)（约 2.8 MB）；[发行说明](https://github.com/thomasalpha1/TriStatus/releases/tag/v0.5.0-preview.1) · [SHA-256 校验文件](https://github.com/thomasalpha1/TriStatus/releases/download/v0.5.0-preview.1/SHA256SUMS.txt)。使用安装包不需要 Xcode 或编译器。
2. 打开 DMG，将完整 `TriStatus.app` 拖到 Applications；替换旧副本前先退出。
3. 从 Applications 打开，查看**菜单栏**，不是 Dock；应用没有登录自启。

**遇到系统拦截：** 阅读 [Apple 官方说明](https://support.apple.com/en-us/102445)，仅在信任来源时自行决定是否批准单个应用；无法确认时停止安装。不要关闭全局 Gatekeeper，也不要执行移除隔离属性的终端命令。真实下载隔离标记和另一台 Mac 的安装流程仍未验证。[完整安装说明 →](docs/USER-GUIDE.zh-CN.md#安装)

## 系统要求

- **部署目标：** macOS 14 及以上。
- **已验证环境：** 开发者的 Apple Silicon Mac；Intel、其他硬件及所有目标系统版本尚未完整验证。
- **源码构建：** 配备 Swift 6 编译器的 Xcode 和 Python 3，无第三方依赖。

## 从源码构建

```sh
git clone https://github.com/thomasalpha1/TriStatus.git
cd TriStatus
python3 scripts/build.py
open .build/phase4b2/TriStatus.app
```

构建脚本先运行自动检查，再生成当前架构的本机 ad-hoc 签名应用；不会自动启动、请求定位或修改系统音频。打开构建版本前先退出其他副本。

本机使用时将完整 `TriStatus.app` 放入 `/Applications`。从 Applications 打开后看**菜单栏**，应用不显示 Dock 图标，也不会在重启后自动启动。[安装、更新和卸载说明 →](docs/USER-GUIDE.zh-CN.md#安装)

## 隐私与限制

正式应用没有后台服务器请求、账号、遥测或更新服务。仅在你明确请求显示 Wi-Fi 名称时按需申请定位；不采集坐标、不读取 Wi-Fi 密码。音频写入只响应用户控件操作。[隐私说明 →](docs/PRIVACY.zh-CN.md)

**已知问题：** 同一版本使用期间偶尔再次出现 Wi-Fi 名称授权提示，根因未确认；基础网络状态仍可用。没有将该问题标为已修复。[已知问题与未测环境 →](docs/KNOWN-ISSUES.zh-CN.md)

## 文档导航

- [说明书与常见问题](docs/USER-GUIDE.zh-CN.md) · [English user guide](docs/USER-GUIDE.md)
- [架构](docs/ARCHITECTURE.zh-CN.md) · [工程案例](docs/ENGINEERING.zh-CN.md)
- [测试范围](docs/TESTING.zh-CN.md) · [变更记录](CHANGELOG.md)
- [参与贡献](CONTRIBUTING.zh-CN.md) · [支持与反馈](SUPPORT.md) · [安全报告](SECURITY.md)

## 致谢与项目定位

TriStatus 的产品思路受到 [Status Trio](https://github.com/lingyired/status-trio) 启发，开发过程中也参考了其菜单栏交互与面板生命周期处理思路。感谢原作者公开分享实现与经验。

TriStatus 是独立维护的轻量实现，聚焦电池、当前网络与音量的基础功能；网络管理交由 macOS 系统设置处理。Status Trio 的许可证见其 [Apache-2.0 LICENSE](https://github.com/lingyired/status-trio/blob/main/LICENSE)。

## 开发与许可

项目使用 AI 辅助实现、测试和文档迭代；产品需求与交互选择由维护者主导。实际构建和测试范围均有记录，不暗示所有 Mac 已验证。

[MIT License](LICENSE) © 2026 [thomasalpha1](https://github.com/thomasalpha1)。

如果 TriStatus 对你有用，欢迎 Star，或通过具体的问题反馈帮助改进。
