<p align="center">
  <img src="macos/Assets.xcassets/AppIconImage.imageset/macOS-AppIcon-256px-128pt@2x.png" alt="PaneJet" width="128">
</p>

<h1 align="center">PaneJet</h1>

<p align="center">
  原生 macOS 终端，在同一窗口中浏览本地目录和管理 SSH 文件
</p>

<p align="center">
  <a href="https://github.com/vein-cyber/panejet/releases/latest">下载最新版</a>
  ·
  <a href="https://github.com/vein-cyber/panejet/releases">更新记录</a>
</p>

## 主要功能

- **终端工作区**支持多窗口、标签页和分屏，可自定义主题、字体、快捷键与窗口透明度。
- **文件侧栏**可跟随当前终端的工作目录，浏览和预览本地与远程文件，并支持新建文件夹、重命名和删除。通过 SSH 连接时，可在侧栏上传和下载文件。
- **可视化设置**支持搜索配置项、预览外观和恢复最近 7 份配置备份。
- **简体中文界面**覆盖菜单、设置、提示和命令面板，跟随 macOS 的应用语言设置。

## 下载与安装

PaneJet 支持 **macOS 13 及以上版本**。通用版安装包适用于 Apple Silicon 和 Intel Mac。

1. 从 [GitHub Releases](https://github.com/vein-cyber/panejet/releases/latest) 下载 macOS 通用版 ZIP 并解压。
2. 将 `PaneJet.app` 拖入“应用程序”文件夹，然后打开。手动更新时，先退出正在运行的应用，再替换应用文件。

安装包未经过 Apple 公证。首次打开时若被 macOS 拦截，可在“系统设置 → 隐私与安全性”中选择“仍要打开”。

后续可通过“PaneJet → 检查更新”升级。从 `v0.2.x` 升级时，需按上述步骤手动安装一次。

## 快速使用

- 按 `⌘,` 打开设置，修改后点击“保存并重新加载”。也可在设置窗口的更多菜单中选择“打开配置文件”。
- 点击窗口右上角的侧栏按钮，或选择“显示 → 文件管理”。侧栏可放在窗口左侧或右侧，并可调整宽度。
- 在终端中用 `ssh` 连接远程主机后，可在侧栏浏览远程文件。远程目录跟随依赖远程 shell 报告当前目录，自动设置支持 Bash 4 及以上版本和 Zsh。没有目录报告时，仍可在已连接的侧栏中手动浏览和传输文件。
- 如需单独为 PaneJet 选择简体中文，在“系统设置 → 通用 → 语言与地区 → 应用程序”中设置语言，然后重新启动 PaneJet。

### 配置文件与命令

PaneJet 按以下顺序读取配置。两处都设定了同一个配置项时，Application Support 中的值优先。

1. `$XDG_CONFIG_HOME/panejet/config.panejet`，默认是 `~/.config/panejet/config.panejet`
2. `~/Library/Application Support/com.vein-cyber.panejet/config.panejet`

自定义主题放在 `$XDG_CONFIG_HOME/panejet/themes`，默认是 `~/.config/panejet/themes`。升级后，如果目标配置目录尚未创建，PaneJet 会尝试导入旧配置和自定义主题。

从终端编辑配置时，可调用应用包内的命令：

```sh
/Applications/PaneJet.app/Contents/MacOS/ghostty +edit-config
```

命令使用 `$VISUAL` 或 `$EDITOR` 指定的编辑器。保存后，在 PaneJet 中选择“重新加载配置”使修改生效。

## 许可证与署名

PaneJet 基于 [Ghostty](https://github.com/ghostty-org/ghostty) 开发，项目采用 [MIT 许可证](LICENSE)。

设置界面图标改编自 [Reicon](https://github.com/dqev/reicon)，详见[第三方授权与署名](macos/ThirdParty/reicon/Reicon-NOTICES.txt)。
