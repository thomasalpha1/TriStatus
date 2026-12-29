# TriStatus

![TriStatus application icon](docs/images/app-icon-navy.png)

**一个菜单栏图标，查看电池、网络与音量。**

A lightweight native macOS menu bar utility for battery, network and volume — built with Swift, SwiftUI and AppKit.

当前为源码预览版本（应用内 V0.5 Build15）。维护者：[thomasalpha1](https://github.com/thomasalpha1)。本仓库首次发布仅提供源码；没有可下载的已公证安装包。

## 功能

- 开口电量圆环：真实电量、低电量警示、充电与供电状态。
- 网络：Wi-Fi / Ethernet / 离线；在权限允许时按需显示当前 Wi-Fi 名称。
- 音量：四点指示、滑块、静音、可用输出设备切换；蓝牙输出显示蓝色圆点。
- 原生无箭头面板，支持 Esc 和外部点击关闭；简体中文 / English / 跟随系统。
- 电池、Wi-Fi、声音的系统设置入口，以及本地帮助和确认重置。

没有 Wi-Fi 扫描、网络管理、密码读取、独立蓝牙管理、登录自启、遥测或自动更新。鼠标滚轮用于滚动页面，不调节音量。

## 图标预览

![Synthetic icon rendering](docs/images/icon-render-preview.png)

图中是程序生成的合成状态，不是当前系统读数；设计自早期版本沿用。真实界面截图发布前需隐去 SSID 和私人设备名称。

## 从源码构建

部署目标为 macOS 14+，需要具备 Swift 6 编译器的 Xcode 和 Python 3。仅当前 Apple Silicon 开发环境经过验证；其他系统、架构和设备兼容性未作保证。没有第三方依赖。

```sh
python3 scripts/build.py
open .build/phase4b2/TriStatus.app
```

构建脚本先执行自动回归，再生成本机架构的 ad-hoc 签名应用；不会自动启动它。打开前先退出其他 TriStatus 副本。

如需安装，退出应用后将完整 TriStatus.app 复制到 Applications，再打开。重启后需手动启动。卸载时先退出，将 app 移到废纸篓即可；没有需要移除的登录辅助服务。偏好可保留，重置只影响本应用选项，不改系统音量、网络或权限。

此本地签名构建未经过 Developer ID 签名或公证，不等同于可在其他 Mac 直接安装的发行包；不要关闭 Gatekeeper 或改动系统安全策略。

## 技术与测试

- 公开 IOKit 电源、Network、CoreAudio、CoreWLAN 和 Core Location API。
- 事件驱动基础状态，配合有限低频恢复刷新；阻塞读取在后台、单飞运行，超时结果隔离。
- 音频只响应用户明确操作写入，之后回读真实状态；虚拟主音量兼容及部分失败保护。
- 音频状态与概览 UI 更新隔离，保留稳定视图身份。
- 自动音频写入测试使用内存后端；不修改测试机器的真实音量、默认输出或隐私授权。

本机曾完成连续 120 分钟清醒采样与 24 小时墙钟日常驻留。后者包含睡眠，有效 CPU 采样约 7 小时 46 分钟，不能称为 24 小时连续有效采样或无泄漏证明。详见 [测试范围](docs/TESTING.md)。

## 隐私与已知限制

没有遥测、账户、后台联网、扫描或密码读取。定位只为系统允许读取当前 SSID，需用户明确操作；不采集坐标。关闭面板清空名称，普通构建不写诊断文件。

**已知问题：** 同一版本使用期间，用户偶尔再次看到“显示 Wi-Fi 名称”，点击后再次出现系统定位授权弹窗。尚未确认根因或修复；其他基础网络显示仍可用。

[架构](docs/ARCHITECTURE.md) · [隐私](docs/PRIVACY.md) · [已知问题](docs/KNOWN-ISSUES.md)

## 致谢与项目定位

TriStatus 的产品思路受到 [Status Trio](https://github.com/lingyired/status-trio) 启发，开发过程中也参考了其菜单栏交互与面板生命周期的处理思路。感谢原作者公开分享实现与经验。

TriStatus 是独立维护的轻量实现，聚焦电池、当前网络与音量的三合一显示和基础操作；网络管理交由 macOS 系统设置处理，不包含高级监控或 Wi-Fi 扫描。

Status Trio 的许可证见其 [Apache-2.0 LICENSE](https://github.com/lingyired/status-trio/blob/main/LICENSE)。

## 开发与许可

项目使用 AI 辅助实现、测试和文档迭代；产品需求与交互选择由维护者主导，发布内容在公开前由维护者审阅。

MIT License © 2026 thomasalpha1，参见 [LICENSE](LICENSE)。
