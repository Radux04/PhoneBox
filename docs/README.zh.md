<p align="center"><img src="../agent/PhoneBox.Agent/phonebox.ico" width="72" alt="PhoneBox 图标"></p>

<h1 align="center">PhoneBox</h1>

<p align="center">
  <a href="../README.md">English</a> ·
  <a href="README.tr.md">Türkçe</a> ·
  <a href="README.de.md">Deutsch</a> ·
  <a href="README.fr.md">Français</a> ·
  <a href="README.es.md">Español</a> ·
  <a href="README.it.md">Italiano</a> ·
  <a href="README.pt.md">Português</a> ·
  <a href="README.pt-BR.md">Português (Brasil)</a> ·
  <a href="README.ro.md">Română</a> ·
  <a href="README.nl.md">Nederlands</a> ·
  <a href="README.pl.md">Polski</a> ·
  <a href="README.ru.md">Русский</a> ·
  <a href="README.el.md">Ελληνικά</a> ·
  <a href="README.vi.md">Tiếng Việt</a> ·
  <b>中文 (简体)</b> ·
  <a href="README.ja.md">日本語</a> ·
  <a href="README.ko.md">한국어</a> ·
  <a href="README.id.md">Bahasa Indonesia</a> ·
  <a href="README.th.md">ไทย</a> ·
  <a href="README.uk.md">Українська</a> ·
  <a href="README.hi.md">हिन्दी</a> ·
  <a href="README.cs.md">Čeština</a> ·
  <a href="README.ar.md">العربية</a> ·
  <a href="README.zh-Hant.md">中文（繁體）</a>
</p>

<p align="center"><b>将 iPad、iPhone 或闲置的 Android 手机变成 Mac 的桌面面板。</b><br>
通过 Wi-Fi 或 USB 查看 Mac 状态、Claude Code 会话与配额，播放音乐并触控操作。</p>

<p align="center"><a href="https://github.com/Radux04/PhoneBox/releases"><b>下载 Mac 版</b></a></p>

<p align="center">
  <a href="https://github.com/Radux04/PhoneBox/actions/workflows/build.yml"><img src="https://github.com/Radux04/PhoneBox/actions/workflows/build.yml/badge.svg" alt="build"></a>
  <img src="https://img.shields.io/badge/macOS-15%2B-000000" alt="macOS 15+">
  <img src="https://img.shields.io/badge/iOS%20%C2%B7%20iPadOS-15%2B-000000" alt="iOS / iPadOS 15+">
  <img src="https://img.shields.io/badge/Android-5%2B-3ddc84" alt="Android 5+">
  <a href="../LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue" alt="MIT"></a>
</p>

<p align="center"><img src="screenshots/ipad.jpg" width="900" alt="iPad 上的面板，Mac 名称已模糊处理。"><br>
<sub>iPad 上的面板，Mac 名称已模糊处理。</sub></p>

本仓库基于 [ersinkoc/phonebox](https://github.com/ersinkoc/phonebox)，新增了原生 Mac 应用、iPad 布局以及面板的 macOS 外观。

## 新功能

- **原生 Mac 应用**：位于菜单栏，使用 Swift 编写；页面编辑器带实时预览，手机（12 × 6）和 iPad（12 × 10）各有独立页面，更新经过签名。界面为意大利语。
- **macOS 主题：** 黑色背景与 Liquid Glass 风格的卡片，仅在连接 Mac 时显示。
- **Dock：** 显示 Mac 上打开的应用；圆点标示最前面的应用，轻点即可将应用置于前台。
- **音乐与 Spotify**：带封面和音量。在 iPad 和 iPhone 上，控件类似 Apple Music，音量条竖直，大小可调。
- **Claude Code：** 配额、正在运行的会话，以及可在面板上回应的权限请求。
- **跟随 Mac 屏幕：** 面板随屏幕一同熄灭和点亮（默认关闭）。

## 在 Mac 上安装

1. 需要 **macOS 15 或更高版本**。从 [GitHub Releases](https://github.com/Radux04/PhoneBox/releases) 下载 zip 并核对 SHA-256。
2. 解压后将 **PhoneBox Native.app** 移到“应用程序”并打开。
3. 该应用**未经 Apple 公证**：请在**系统设置 › 隐私与安全性 › 仍要打开**中允许。Intel 版本从未运行过。

- **iPad 或 iPhone：** 使用 Xcode 构建应用（[ios/PhoneBox](../ios/PhoneBox/README.md)）。在 Mac 应用的设置中打开 **Consenti il collegamento via Wi-Fi**，选择 **Associa un dispositivo…** 并扫描二维码。
- **Android：** 安装 adb，开启 USB 调试并连接数据线。要使用新功能，请从本仓库源码构建应用。

使用免费的 Apple 开发者账户时，iOS 应用每 7 天需要重新安装。

Mac 应用尚不支持 Docker、OBS、Home Assistant、Discord 以及原版代理的其他集成。

## 原版代理（Windows、Linux、macOS）

以下内容介绍原项目。其中的命令安装的是原项目的版本，不含上述功能。

<p align="center"><img src="hero-0.6.png" width="900" alt="三部手机上的 PhoneBox 示例"><br>
<sub>使用演示数据的示例布局。</sub></p>

PhoneBox 将全屏 **Android 应用**与轻量级**桌面代理**配对。通过浏览器可视化编辑器打造专属面板：**123 个小组件**、**30 个模板**、多页面以及实时预览。

## 主要功能

| 用途 | 手机端显示内容 |
|---|---|
| **电脑监控** | CPU、GPU、内存、磁盘、网络与 Ping；图表、GPU 详情与进程管理 |
| **AI 编程** | Claude、Codex 与 Antigravity 配额及消耗预测；本地 Claude Code 与 Codex 会话；GitHub 审查与 CI 状态 |
| **触控操作** | 应用与网址快捷键、宏命令；通过 [Control Deck](CONTROL-DECK.md) 控制应用音量、麦克风、媒体、OBS 与系统 |
| **日常工具** | 正在播放、网络电台、时钟、天气、日历、笔记、清单、番茄钟与计时器 |
| **自动化** | Webhook 推送与通知、Home Assistant 控制以及响应电脑活动的自动化规则 |

## 快速开始

### 1. 安装桌面代理

**Windows 10/11 x64**（PowerShell）：

```powershell
irm https://raw.githubusercontent.com/ersinkoc/phonebox/main/setup.ps1 | iex
```

**Linux 或 macOS**：

```sh
curl -fsSL https://raw.githubusercontent.com/ersinkoc/phonebox/main/setup.sh | bash
```

安装完成后会自动打开设置页面 <http://127.0.0.1:8765>。详见[安装指南](SETUP.md)。

### 2. 连接手机

| USB | 仅 Wi-Fi |
|---|---|
| 开启 **开发者选项 → USB 调试**并连接数据线。 | 从[最新发布](https://github.com/ersinkoc/phonebox/releases/latest)安装 APK，开启 **Wi-Fi & Tailscale** 并扫描配对二维码。 |

### 3. 自定义面板

打开 <http://127.0.0.1:8765>，在**页面**中选择模板，在 12×6 网格上拖拽调整小组件，然后点击**保存**。

## 文档

| 指南 | 内容 |
|---|---|
| [安装与连接](SETUP.md) | 安装选项、USB、Wi-Fi、Tailscale、更新与故障排查 |
| [用户指南](GUIDE.md) | 模板库、小组件、AI 集成、编辑器、Webhook 与规则 |
| [外观](APPEARANCE.md) | 字体、表面样式、预设与实时预览 |
| [Control Deck](CONTROL-DECK.md) | 音频、媒体、OBS、快捷键与任务 |
| [开发指南](DEVELOPMENT.md) | 架构、本地演示服务器、构建与测试 |
| [隐私政策](../PRIVACY.md) | 外部连接说明与安全性 |

## 许可证

[MIT](../LICENSE)
