# App views / 应用界面

[English README](../README.md) · [中文主页](../README.zh-CN.md)

These images render the actual panel and Settings components used by the app, with isolated demonstration values. They are not live readings or screenshots of the maintainer’s network. The renderer starts no system providers and links the read-only test audio backend, never the CoreAudio writer. Inactive offscreen controls/material can look different from an active panel over your desktop.

以下图片复用实际面板与设置组件，使用隔离的演示数值，不是维护者网络或实时状态截图。渲染程序不启动系统采集，使用只读音频测试后端，不链接真实 CoreAudio 写入。离屏视图的非激活控件和材质可能与实际桌面上的激活面板略有区别。

| English | 简体中文 |
| --- | --- |
| <img src="images/panel-en.png" width="340" alt="English panel with demo data"> | <img src="images/panel-zh-CN.png" width="340" alt="中文面板，演示数据"> |
| <img src="images/settings-en.png" width="460" alt="English Settings"> | <img src="images/settings-zh-CN.png" width="460" alt="中文设置"> |

## Reproduce / 重新生成

On a Mac with the source-build prerequisites and a GUI session / 在具备构建条件和 GUI 会话的 Mac 上：

```sh
python3 scripts/render_panel_preview.py
```

The helper uses a unique disposable preferences suite and removes it on normal exit. No installed app preferences, system audio, networks or Location permissions are changed. No screenshots of other apps are captured.

辅助程序使用一次性独立偏好域，正常退出清理。不修改已安装应用设置、系统音频、网络或定位权限，也不截取其他应用。
