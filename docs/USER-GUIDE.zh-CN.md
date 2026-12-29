# 使用说明书

[English](USER-GUIDE.md) · 简体中文 · [项目主页](../README.zh-CN.md)

## 安装

**Preview 1 · V0.5 Build15：** [下载 Apple Silicon DMG](https://github.com/thomasalpha1/TriStatus/releases/download/v0.5.0-preview.1/TriStatus-macOS-arm64-preview.dmg)、[发行说明](https://github.com/thomasalpha1/TriStatus/releases/tag/v0.5.0-preview.1)、[校验文件](https://github.com/thomasalpha1/TriStatus/releases/download/v0.5.0-preview.1/SHA256SUMS.txt)。尚无 Homebrew 安装命令。本包只有 ad-hoc 签名，没有 Developer ID 或 Apple 公证，macOS 可能拦截；Gatekeeper 评估实际拒绝。Intel、另一台 Mac 和真实下载隔离标记下的安装仍未验证。

1. 在 Apple Silicon Mac 上下载上方 DMG，不需要编译器。开发者也可按[源码构建说明](../README.zh-CN.md#从源码构建)操作。
2. 从菜单栏图标的右键菜单退出已运行的 TriStatus。
3. 打开 DMG，将完整 `TriStatus.app` 拖入 Applications，不要只复制其中的可执行文件；源码构建的 App 位于 `.build/phase4b2/`。
4. 从 Applications 打开，查看**菜单栏**中的组合图标；没有 Dock 窗口是正常现象。

若 macOS 拦截，先阅读 [Apple 官方说明](https://support.apple.com/en-us/102445)，自行判断是否信任这个应用。不要全局关闭 Gatekeeper 或执行移除隔离属性的命令；无法确认时停止安装。本机签名和 DMG 校验通过，不代表真实下载隔离或另一台 Mac 安装已通过。

### 更新 Preview 或本地构建

先退出旧应用，下载所需 Preview（或构建源码），再用完整新 App 替换 Applications 中的副本。保持只打开一个副本。源码更新为手动操作，没有应用内自动更新；签名身份变化可能影响系统权限识别，跨 Mac 升级未充分验证。

### 重启 Mac 以后

手动打开 `/Applications/TriStatus.app`。应用没有安装登录项或自启服务。

### 卸载

先 Quit，再将 `/Applications/TriStatus.app` 移到废纸篓。偏好可保留，没有特权 Helper 或登录服务需要删除。卸载无需先重置应用，也不要批量删除 Library 目录或修改系统音频/网络设置。

## 图标含义

| 状态 | 含义 |
| --- | --- |
| 开口电池圆环 | 按实际电量显示进度，底部开口是设计的一部分 |
| 红色圆环 | 电量小于或等于 20% |
| 绿色圆环 | 高于 20% 且正在充电，低电量红色优先 |
| 中央 Wi-Fi / 有线 / 离线符号 | 当前连接类型，不做外部联网探测 |
| 0 个亮音量点 | 静音或零音量，未点亮部分保持暗色 |
| 1 / 2 / 3 / 4 个亮点 | 分别对应 (0–25] / (25–50] / (50–75] / (75–100]% 音量 |
| 蓝色音量点 | 当前输出被可靠识别为蓝牙音频设备 |
| 空心音量点 | 无法读取音量，不伪装成零音量 |

面板显示更精确的音量百分比和实际设备状态。网络类型不能证明网站或互联网一定可访问。Finder 中的应用图标是固定品牌图，不显示实时状态。

## 面板开关

- 左键图标打开或关闭面板。
- Esc、点击普通应用窗口或其他菜单栏项目可关闭面板。
- 右键图标显示 Settings、About 和 Quit。
- 内容过多时可以滚动；任何区域的滚轮，包括音量滑块上方，都不会修改音量。

## 电池和网络

Battery 显示系统报告的百分比、供电和充电状态；读不到时显示不可用，不当作 0%。标题右侧的“设置”打开系统电池设置。

Network 显示 Wi-Fi、Ethernet 或离线。需要 SSID 时点击“显示 Wi-Fi 名称”，系统可能请求定位；这是可选操作。应用不采集坐标、不扫描附近网络、不读取保存网络/密码、不修改连接。

拒绝后仍能查看基础连接状态和打开系统 Wi-Fi 设置。完整真机拒绝流程及重复提示行为尚未全面验证。名称刷新控件只刷新当前名称，不会执行扫描。

## 音频控制

拖动滑块修改当前输出的音量；设备支持时可静音/恢复。点击可用输出将其设为默认音频输出，不会配对或主动连接蓝牙设备。AirPods 请先通过 macOS 连接。

设备不提供所需可读/可写属性时控件会禁用。应用在写入后回读状态，并响应系统外部修改。设备可能断开或拒绝操作，不能认为点击就一定切换成功。参见[已知限制](KNOWN-ISSUES.zh-CN.md)。

Volume 标题右侧“设置”打开系统声音设置。自动写入测试使用内存后端，不修改真实音量。

## 语言、重置和帮助

右键 → Settings 选择跟随系统、简体中文或 English，立即生效；其他系统语言回退为英语。设置中的 Help 打开本地帮助。

“重置所有设置”会先确认，再恢复应用的语言和蓝牙圆点颜色偏好；不会修改系统音量、静音、输出设备、Wi-Fi、蓝牙或隐私权限。取消则不改变设置。菜单栏图标固定目标 24 pt，并按系统高度等比适配；没有图标或面板大小设置。

## 常见问题

**打开后看不到窗口？** 查看菜单栏。应用没有 Dock 图标；点击组合图标打开面板。

**为什么 Wi-Fi 名称需要定位？** macOS 对当前 SSID 有访问限制。TriStatus 只为名称使用授权，不采集坐标；面板关闭清空名称。

**为什么又要求授权？** 已收到同版本偶发重复提示的反馈，根因未确认或修复。基础状态仍可用，不建议为了排查就重置系统隐私设置。

**为什么滑块或静音不可用？** 部分设备不公开可控制的音量或静音属性，可用设备自身控件或系统声音设置；这不是要求额外授权。

**重启后找不到图标？** 从 Applications 手动打开，本应用没有自启。确认只运行一个副本。

**如何反馈？** 见[支持与反馈](../SUPPORT.md)，附最小复现步骤并隐去网络名和私人设备名。另见[隐私](PRIVACY.zh-CN.md)与[已知问题](KNOWN-ISSUES.zh-CN.md)。

## Interface examples / 界面展示

[Actual app views with demonstration data / 使用演示数据的实际界面](SCREENSHOTS.md) · [Preview preparation and limits / 预览包准备与限制](PREVIEW-DISTRIBUTION.md)
