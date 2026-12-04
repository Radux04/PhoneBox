<p align="center"><img src="../agent/PhoneBox.Agent/phonebox.ico" width="72" alt="PhoneBox"></p>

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
  <a href="README.zh.md">中文 (简体)</a> ·
  <a href="README.ja.md">日本語</a> ·
  <a href="README.ko.md">한국어</a> ·
  <a href="README.id.md">Bahasa Indonesia</a> ·
  <a href="README.th.md">ไทย</a> ·
  <a href="README.uk.md">Українська</a> ·
  <a href="README.hi.md">हिन्दी</a> ·
  <a href="README.cs.md">Čeština</a> ·
  <a href="README.ar.md">العربية</a> ·
  <b>中文（繁體）</b>
</p>

<p align="center"><b>將 iPad、iPhone 或閒置的 Android 手機變成 Mac 的桌面面板。</b><br>
透過 Wi-Fi 或 USB 查看 Mac 狀態、Claude Code 工作階段與配額，播放音樂並觸控操作。</p>

<p align="center"><a href="https://github.com/Radux04/PhoneBox/releases"><b>下載 Mac 版</b></a></p>

<p align="center">
  <a href="https://github.com/Radux04/PhoneBox/actions/workflows/build.yml"><img src="https://github.com/Radux04/PhoneBox/actions/workflows/build.yml/badge.svg" alt="build"></a>
  <img src="https://img.shields.io/badge/macOS-15%2B-000000" alt="macOS 15+">
  <img src="https://img.shields.io/badge/iOS%20%C2%B7%20iPadOS-15%2B-000000" alt="iOS / iPadOS 15+">
  <img src="https://img.shields.io/badge/Android-5%2B-3ddc84" alt="Android 5+">
  <a href="../LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue" alt="MIT"></a>
</p>

<p align="center"><img src="screenshots/ipad.jpg" width="900" alt="iPad 上的面板，Mac 名稱已模糊處理。"><br>
<sub>iPad 上的面板，Mac 名稱已模糊處理。</sub></p>

本儲存庫以 [ersinkoc/phonebox](https://github.com/ersinkoc/phonebox) 為基礎，新增了原生 Mac App、iPad 版面以及面板的 macOS 外觀。

## 新功能

- **原生 Mac App**：位於選單列，以 Swift 撰寫；頁面編輯器附即時預覽，手機（12 × 6）與 iPad（12 × 10）各有獨立頁面，更新經過簽署。介面為義大利文。
- **macOS 主題：** 黑色背景與 Liquid Glass 風格的方塊，僅在連接 Mac 時顯示。
- **Dock：** 顯示 Mac 上開啟的 App；圓點標示最前方的 App，點一下即可將 App 帶到前方。
- **音樂與 Spotify**：附封面與音量。在 iPad 與 iPhone 上，控制項類似 Apple Music，音量條直立，大小可調。
- **Claude Code：** 配額、執行中的工作階段，以及可在面板上回覆的權限請求。
- **跟隨 Mac 螢幕：** 面板隨螢幕一同熄滅與亮起（預設關閉）。

## 在 Mac 上安裝

1. 需要 **macOS 15 或以上版本**。從 [GitHub Releases](https://github.com/Radux04/PhoneBox/releases) 下載 zip 並核對 SHA-256。
2. 解壓縮後將 **PhoneBox Native.app** 移到「應用程式」並開啟。
3. 此 App **未經 Apple 公證**：請在**系統設定 › 隱私權與安全性 › 強制打開**中允許。Intel 版本從未執行過。

- **iPad 或 iPhone：** 使用 Xcode 建置 App（[ios/PhoneBox](../ios/PhoneBox/README.md)）。在 Mac App 的設定中開啟 **Consenti il collegamento via Wi-Fi**，選擇 **Associa un dispositivo…** 並掃描條碼。
- **Android：** 安裝 adb，開啟 USB 偵錯並接上傳輸線。若要使用新功能，請從本儲存庫原始碼建置 App。

使用免費的 Apple 開發者帳號時，iOS App 每 7 天需要重新安裝。

Mac App 尚不支援 Docker、OBS、Home Assistant、Discord 以及原版代理程式的其他整合。

## 原版代理程式（Windows、Linux、macOS）

以下內容介紹原專案。其中的指令安裝的是原專案的版本，不含上述功能。

<p align="center"><img src="hero-0.6.png" width="900" alt="PhoneBox 顯示自動化、家庭和計劃頁面 Android 電話"></p>

## 可以做什麼

- 監控 CPU、GPU、記憶體、磁碟、網路和執行中的處理程序。
- 查看 Claude 和 Codex 工作階段、AI 使用額度、GitHub 審查與 CI 狀態。
- 透過 Control Deck 執行捷徑和巨集，調整音訊並控制 OBS。
- 顯示時鐘、天氣、日曆、筆記、媒體和 Home Assistant 控件。
- 使用視覺化編輯器配置頁面與小工具，並在儲存前預覽變更。

<p align="center"><a href="tour-0.6.mp4"><img src="tour-0.6.gif" width="780" alt="PhoneBox 遊戲展示通知、權限提示和自動頁面切換"></a><br>
<sub>示範資料：通知、權限提示和自動頁面切換。 <a href="tour-0.6.mp4">觀看 MP4</a></sub></p>

## 快速入門

使用 Android 5.0 或更高版本的手機(建議使用 Android 6 或更高版 本)和受支持的電腦。

### 1. 安裝桌面代理

在 Windows 10/11 x64 上，請在 PowerShell 執行以下指令。

```powershell
irm https://raw.githubusercontent.com/ersinkoc/phonebox/main/setup.ps1 | iex
```

在 Linux 或 macOS 上，請用一般使用者帳號執行以下指令。

```sh
curl -fsSL https://raw.githubusercontent.com/ersinkoc/phonebox/main/setup.sh | bash
```

安裝指令碼會驗證發行檔的總和檢查碼並開啟設定頁面，也能透過 USB 安裝手機應用程式。再次執行可更新或修復安裝，並保留設定與配對。

### 2. 連接電話

從 Windows 托盤打開設定頁面或訪問下方的地址。 <http://127.0.0.1:8765>

- USB 連線。開啟手機上的 USB 偵錯，接上可傳輸資料的連接線，並允許電腦連線。使用安裝程式或設定編輯器中的手機應用程式安裝按鈕。
- Wi-Fi 連線。安裝最新發行版本的 APK。在電腦端代理程式的設定中開啟 Wi-Fi，儲存後重新啟動。選擇透過 Wi-Fi 配對手機，掃描 QR 碼，並確認兩台裝置上顯示的確認碼相同。

## 隱私和安全

PhoneBox 會直接連接手機與電腦。無須註冊帳號，也不會傳送遙測資料。部分選用的小工具會連線到您設定的服務。

## 文件

- [安裝、簽名和故障排除](SETUP.md)
- [用戶指南和小工具畫廊](GUIDE.md)
- [主題、字體和預覽](APPEARANCE.md)
- [Control Deck 指南](CONTROL-DECK.md)
- [開發和測試](DEVELOPMENT.md)
- [隱私政策](../PRIVACY.md)
- [變更日誌](../CHANGELOG.md)

## 授權

[PhoneBox 是以MIT授權條款發佈的](../LICENSE)
