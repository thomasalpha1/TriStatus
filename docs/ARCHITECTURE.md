# 架构

Swift + SwiftUI + AppKit；无第三方运行依赖。

- AppDelegate / StatusPanel：唯一菜单栏状态项、无箭头面板、生命周期和临时鼠标监听。监听只在面板显示时存在。
- SystemState / PanelOverviewState：协调电池/网络/音频，隔离音频高频 UI 更新与概览布局。
- SystemReaders / CoreAudioOutput：公开系统接口。读取失败保留未知，不冒充真实零值。
- AudioControls：用户操作校验、设备/能力变化保护、内存后端测试及真实状态回读。
- WiFiNameState：明确操作申请定位、仅有权限且当前面板显示时读取 SSID；单飞和过期结果隔离。
- AppPreferences / AppStrings：本应用偏好与原生双语资源。重置不修改系统配置。

同步系统调用不可因 Swift Task 取消就视为底层停止。超时后仍保留在途槽位至返回，避免排队堆积。没有网络扫描、连接管理、外部服务器请求或特权 helper。
