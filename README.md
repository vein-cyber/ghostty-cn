<p align="center">
  <img src="macos/Assets.xcassets/AppIconImage.imageset/macOS-AppIcon-256px-128pt@2x.png" alt="PaneJet" width="128">
</p>

<h1 align="center">PaneJet</h1>

<p align="center">
  内置本地与 SSH 文件侧栏的原生 macOS 终端
  <br>
  简体中文界面 · 可视化设置 · 标签页与分屏
</p>

<p align="center">
  <a href="https://github.com/vein-cyber/panejet/releases/latest">下载最新版</a>
  ·
  <a href="https://github.com/vein-cyber/panejet/releases">更新记录</a>
  ·
  <a href="https://ghostty.org/docs">使用文档</a>
</p>

## 主要功能

- **简体中文界面**：菜单、设置、提示和命令面板支持中文，跟随 macOS 语言设置。
- **原生设置**：在 macOS 设置窗口搜索和编辑配置、主题与快捷键，实时预览外观，并可恢复最近 7 份配置备份。
- **文件侧栏**：浏览本地及当前 SSH 主机的文件，自动跟随终端目录，支持预览、上传下载、新建、重命名和删除。
- **原生终端体验**：支持多窗口、标签页、分屏，以及主题、终端字体和透明背景设置。
- **应用内更新**：通过本仓库的 GitHub Release 获取更新，不会替换为官方原版。
- **与原版并存**：可与 Ghostty 同时安装，终端配置、应用偏好和系统权限各自独立。

## 下载与安装

支持 **macOS 13 及以上版本**，安装包同时适用于 Apple Silicon 和 Intel Mac。

1. 在 [Releases](https://github.com/vein-cyber/panejet/releases/latest) 下载通用版 ZIP 并解压。
2. 退出旧版，将 `PaneJet.app` 放入“应用程序”后打开。若手动从 GhosttyCN 升级，确认 PaneJet 可以正常打开后，即可移除旧的 `GhosttyCN.app`。

应用未经过 Apple 公证，首次启动若被拦截，请在“系统设置 → 隐私与安全性”中确认打开。
后续可通过“PaneJet → 检查更新”升级；`v0.2.x` 用户需手动安装一次。

从 GhosttyCN 应用内升级后，Finder 中的文件可能仍叫 `GhosttyCN.app`。如需统一文件名，退出应用后可将它改为 `PaneJet.app`。

请从本仓库下载；Ghostty 官方下载页面提供的是原版，不包含本项目的增强功能。

## 快速使用

- **打开设置**：按 `⌘,` 或选择“PaneJet → 设置”，修改后点击“应用并重新加载”；也可编辑原始配置。
- **打开文件侧栏**：点击窗口右上角的侧栏图标，或选择“显示 → 文件管理”。支持左右放置、调整宽度，并保存偏好。
- **切换中文**：在“系统设置 → 通用 → 语言与地区 → 应用程序”中为 PaneJet 选择“简体中文”，退出并重新启动后生效。

### 配置文件

PaneJet 在 macOS 上使用 `~/Library/Application Support/com.vein-cyber.panejet/config.panejet`，也读取 `$XDG_CONFIG_HOME/panejet/config.panejet`（通常是 `~/.config/panejet/config.panejet`）。两处同时存在时，Application Support 的配置后加载。自定义主题放在 `$XDG_CONFIG_HOME/panejet/themes`。

首次使用独立配置时，PaneJet 会从对应的旧 Ghostty 目录复制配置和自定义文件，并将导入的主配置命名为 `config.panejet`。若 PaneJet 的目标目录已经存在，就沿用该目录。指向文件的符号链接会复制为独立文件，指向目录的符号链接需要手动处理。若配置明确引用目录外的文件，仍会按配置中的路径读取。

如果目标目录尚不存在且迁移失败，PaneJet 会暂时读取对应位置的旧配置。可视化设置与 `+edit-config` 继续使用 PaneJet 的独立路径。

## 项目来源与开发

PaneJet 原名 GhosttyCN，基于 [Ghostty](https://github.com/ghostty-org/ghostty) 开发。
原生设置图标改编自 [Reicon](https://github.com/dqev/reicon)，见[图标授权与署名](macos/ThirdParty/reicon/Reicon-NOTICES.txt)。

- [Ghostty 使用文档](https://ghostty.org/docs)
- [开发说明](HACKING.md) · [贡献指南](CONTRIBUTING.md) · [许可证](LICENSE)
