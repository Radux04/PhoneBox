<p align="center"><img src="agent/PhoneBox.Agent/phonebox.ico" width="72" alt="PhoneBox icon"></p>

<h1 align="center">PhoneBox</h1>

<p align="center">
  <b>English</b> ·
  <a href="docs/README.tr.md">Türkçe</a> ·
  <a href="docs/README.de.md">Deutsch</a> ·
  <a href="docs/README.fr.md">Français</a> ·
  <a href="docs/README.es.md">Español</a> ·
  <a href="docs/README.it.md">Italiano</a> ·
  <a href="docs/README.pt.md">Português</a> ·
  <a href="docs/README.pt-BR.md">Português (Brasil)</a> ·
  <a href="docs/README.ro.md">Română</a> ·
  <a href="docs/README.nl.md">Nederlands</a> ·
  <a href="docs/README.pl.md">Polski</a> ·
  <a href="docs/README.ru.md">Русский</a> ·
  <a href="docs/README.el.md">Ελληνικά</a> ·
  <a href="docs/README.vi.md">Tiếng Việt</a> ·
  <a href="docs/README.zh.md">中文 (简体)</a> ·
  <a href="docs/README.ja.md">日本語</a> ·
  <a href="docs/README.ko.md">한국어</a> ·
  <a href="docs/README.id.md">Bahasa Indonesia</a> ·
  <a href="docs/README.th.md">ไทย</a> ·
  <a href="docs/README.uk.md">Українська</a> ·
  <a href="docs/README.hi.md">हिन्दी</a> ·
  <a href="docs/README.cs.md">Čeština</a> ·
  <a href="docs/README.ar.md">العربية</a> ·
  <a href="docs/README.zh-Hant.md">中文（繁體）</a>
</p>

<p align="center"><b>Turn an old Android phone, an iPad or an iPhone into a desk panel and touch control deck for your Windows PC, Mac or Linux computer.</b><br>
System stats, AI coding sessions and quotas, music with your Spotify playlists, and touch controls, over USB or paired Wi-Fi.<br>
No root, PhoneBox account or cloud service required.</p>

<p align="center">
  <a href="https://github.com/Radux04/PhoneBox/releases"><b>Download</b></a> ·
  <a href="#quick-start"><b>Quick start</b></a> ·
  <a href="#what-runs-where"><b>What runs where</b></a>
</p>

<p align="center">
  <a href="https://github.com/Radux04/PhoneBox/actions/workflows/build.yml"><img src="https://github.com/Radux04/PhoneBox/actions/workflows/build.yml/badge.svg" alt="Build status"></a>
  <img src="https://img.shields.io/badge/Windows-10%20%C2%B7%2011-0078d4" alt="Windows 10 and 11">
  <img src="https://img.shields.io/badge/macOS-15%2B-000000" alt="macOS 15+">
  <img src="https://img.shields.io/badge/Linux-x64%20%C2%B7%20ARM64-fcc624" alt="Linux x64 and ARM64">
  <img src="https://img.shields.io/badge/Android-5%2B-3ddc84" alt="Android 5+">
  <img src="https://img.shields.io/badge/iOS%20%C2%B7%20iPadOS-15%2B-000000" alt="iOS and iPadOS 15+">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue" alt="MIT license"></a>
</p>

<p align="center"><img src="docs/screenshots/ipad.jpg" width="900" alt="PhoneBox on an iPad with the macOS theme: clock, Claude quotas, CPU and RAM, sessions, music controls, Dock and app shortcuts"><br>
<sub>The panel on an iPad, with the computer's name blurred.</sub></p>

This repository is based on [ersinkoc/phonebox](https://github.com/ersinkoc/phonebox). It keeps the original agent for
Windows, Linux and macOS, with its **143 widgets** and **30 templates**, and adds:

- a **Windows build** with a Dock widget, a Windows 11 panel theme, a settings window and an installer;
- a **Spotify picker** on the Now Playing widget: your playlists, their songs, search, shuffle, Smart Shuffle and repeat;
- a **native Mac app** in Swift;
- an **iPad layout** and a **macOS look** for the panel.

## What runs where

PhoneBox has two parts. The **agent** runs on the computer: it reads the data and runs the actions. The **app** runs on
the phone or tablet: it shows the panel. The panel is the same on every device, and the agent decides which widgets
it can feed.

| Computer | Agent | Where to get it |
|---|---|---|
| **Windows 10/11** x64 | This repository's agent, with the Windows features below | `PhoneBox-<version>-win-x64-setup.exe` from the [releases](https://github.com/Radux04/PhoneBox/releases) tagged `win-v…`, or [from source](#from-source-on-windows) |
| **macOS 15+** | The native Mac app (Swift, menu bar), or the original .NET agent | `PhoneBox-Native-<version>-macos.zip` from the releases tagged `mac-v…` |
| **Linux** x64 / ARM64 (glibc) | The original .NET agent | [ersinkoc/phonebox](https://github.com/ersinkoc/phonebox) releases, or `dotnet publish` from source |

| Device | App | How to install it |
|---|---|---|
| **Android 5+** phone or tablet | Kotlin app with the panel in a WebView | Built from this repository and installed over USB with adb (no store release) |
| **iPad or iPhone**, iOS 15+ | SwiftUI app with the same panel | Built with Xcode: see [ios/PhoneBox](ios/PhoneBox/README.md) (no releases) |

A device connects over **USB** (Android, through `adb reverse`) or over **paired Wi-Fi** (Android, iPad, iPhone), on
the local network or through Tailscale.

## What is new here

### Windows

- **Dock widget:** the apps in Alt+Tab with their icons, on every virtual desktop. A tap brings an app forward.
- **Windows 11 (Fluent) panel theme**, shown only while a Windows PC is connected.
- **Settings in a PhoneBox window** (WebView2) from the tray icon, and **Start with Windows** as a setting.
- **Follow the PC's screen** (off by default): the panels turn black while Windows is locked, asleep, has its display
  off or shows the screen saver.
- An iPad or iPhone **stays awake** while it shows the panel.
- **An installer** that installs for the current user, without administrator rights.

### Music and Spotify, on every device

- **Spotify picker:** while Spotify plays, on the computer or on the phone, a tap on the Now Playing cover opens a sheet
  drawn like Spotify's own app. It shows your playlists, their songs and a song search. A tap plays a song inside its
  playlist, and **Play** / **Shuffle** start a whole playlist.
- **Shuffle and repeat buttons** that follow the player, as in Spotify: shuffle goes off, shuffle, Smart Shuffle; repeat
  goes off, playlist, song.
- With Music on a Mac, the same sheet in **Apple Music's style**, with the Mac's library. The panel picks the style from
  the app that plays.
- Cover art, seeking and volume, as before. Setup: [Spotify](#spotify).

### Native Mac app

- A small menu bar app in Swift that replaces the .NET agent on the Mac. Its interface is in Italian.
- **Page editor with a live preview:** drag and resize widgets, with separate pages for a phone (12 × 6) and an iPad (12 × 10).
- **Settings window:** page order, panel theme, shortcuts, pairing, quotas, approvals, calendar and album art.
- **Signed updates:** it installs a package only if the release key signed it.
- **Little background work:** readings stop while no panel is connected. With one iPad and Music playing, on an M1, the
  app used 2.1% of one core (one 60-second measurement).
- **macOS theme** (black background, Liquid Glass-style tiles), a **Dock widget** with the Mac's open apps, and
  **Follow the Mac's screen** (off by default).
- Docker, OBS, Home Assistant, Discord and the other integrations below belong to the .NET agent. The Mac app offers
  only the widgets it can feed. Use one of the two on a Mac.

### Panel, on every device

- **iPad layout** (12 × 10), next to the phone's 12 × 6, in every editor.
- **Shortcuts with real app icons**, and options for the text and icon size.
- **Claude Code:** quotas with reset times and forecasts, running sessions, and permission prompts answered from the panel.
- **Music controls like Apple's Music** on the iPad and iPhone: centred transport buttons and an upright volume bar.

## Quick start

### 1. Install the agent on the computer

**Windows:** download `PhoneBox-<version>-win-x64-setup.exe` from the [releases](https://github.com/Radux04/PhoneBox/releases)
tagged `win-v…` and run it. The exe is not signed, so SmartScreen may ask first (**More info › Run anyway**). The
settings open from the tray icon.

<a id="from-source-on-windows"></a>**From source on Windows** (needs the .NET 10 SDK), in PowerShell from the repository:

```powershell
.\scripts\install.ps1 -Autostart
```

**macOS, native app:**

1. Download the zip from the [releases](https://github.com/Radux04/PhoneBox/releases) tagged `mac-v…` and check its SHA-256.
2. Unzip it, move **PhoneBox Native.app** to Applications and open it.
3. The app is **not notarized** (ad-hoc signature), so macOS blocks it at first. Allow it in **System Settings ›
   Privacy & Security › Open Anyway**.

The Intel build is compiled but has never been run. To build from source, with the Xcode command line tools:

```sh
macos/build-app.sh
open "dist/PhoneBox Native.app"
```

**Linux, or the original agent on Windows and macOS:** these commands install the releases of
[ersinkoc/phonebox](https://github.com/ersinkoc/phonebox), without this repository's features. Read the scripts first:
[Windows](setup.ps1) · [Linux/macOS](setup.sh).

```powershell
irm https://raw.githubusercontent.com/ersinkoc/phonebox/main/setup.ps1 | iex
```

```sh
curl -fsSL https://raw.githubusercontent.com/ersinkoc/phonebox/main/setup.sh | bash
```

The [installation guide](docs/SETUP.md) covers options, other ways to install, Wi-Fi, Tailscale and troubleshooting.

### 2. Connect a device

**Android over USB**

1. On the phone, turn on **Developer options › USB debugging**, connect a data cable and accept the prompt with the
   screen unlocked. Samsung phones with **Auto Blocker** on hide USB debugging: turn it off first.
2. Build and install the app. On Windows, with JDK 17 and the Android SDK (Platform 35):

   ```powershell
   .\scripts\install.ps1 -Apk -Serial <device id from "adb devices">
   ```

   On macOS or Linux, build with `cd android && ./gradlew assembleRelease` and install with `adb install -r`.
3. The agent finds the phone and opens the panel. While the phone is connected, the agent keeps its screen on while it
   charges and turns its screen saver off.

**Android, iPad or iPhone over Wi-Fi**

1. In the agent's settings, turn on Wi-Fi access and pair the device with the QR code. On the Mac app: **Consenti il
   collegamento via Wi-Fi**, then **Associa un dispositivo…**.
2. The computer and the device must be on the same network and must reach each other. Routers with **client (AP)
   isolation** block this, which is common on guest networks and some ISP routers. If the device reaches the router
   but not the computer, turn isolation off in the router or use Tailscale.
3. On Windows, the firewall must allow `PhoneBoxAgent.exe` on that network's profile (port 8766).

With a free Apple developer account, an app installed on an iPad or iPhone stops opening after 7 days and has to be
installed again.

### 3. Make it yours

Open the page editor from the agent's settings (Windows tray icon, or the browser on Linux), or **PhoneBox › Gestore
pagine…** in the Mac app's menu. Choose the phone or the iPad layout, add widgets and save.

## Spotify

The picker and the Spotify widgets use your own Spotify developer app. Its credentials stay on the computer.

1. At [developer.spotify.com/dashboard](https://developer.spotify.com/dashboard), choose **Create app**. Select
   **Web API** and add the redirect URI `http://127.0.0.1:8765/api/controls/spotify/callback`.
2. Copy the app's **Client ID** into the agent's settings, **Control Deck › Spotify**. Choose **Connect** and sign in.
   No client secret is needed (PKCE).
3. Playing something needs **Spotify Premium** and a Spotify app that is open on some device.

**Smart Shuffle** has no switch in Spotify's Web API. On Windows the agent presses the shuffle button of Spotify's
desktop app instead. That works only while Spotify runs with its accessibility on, for example from a shortcut in the
Startup folder:

```text
%LOCALAPPDATA%\Microsoft\WindowsApps\Spotify.exe --force-renderer-accessibility --minimized
```

Without it, the shuffle button only turns shuffle on and off. The agent finds the button by its label, in English or
Italian.

Limits: the picker shows your first 50 playlists and the first 100 songs of each. A search returns at most 10 songs,
which is Spotify's own limit. Spotify's editorial playlists do not list their songs.

## Updates

- **Agent:** it checks this repository's releases (`Radux04/PhoneBox`) and installs the newest one that has the agent for
  this computer, for example `PhoneBoxAgent-<version>-win-x64.zip`. Releases for other platforms (`mac-v…`) are skipped.
  Each file is checked against the release's `SHA256SUMS` file. **Automatic updates** are an option in the agent's
  settings.
- **Android app:** the agent installs a new APK with adb, and only while the phone is connected over USB. Android does not
  let an app be installed silently over Wi-Fi. When a release has no APK, build it from source as in the
  [quick start](#2-connect-a-device).
- **Mac app:** it installs only packages that the release key signed.

The sections from here on describe the original agent unless they say otherwise.

## Pages & templates

Start with Home, System, AI quotas, Sessions, Music, Planner, Automation or a Control Deck template, then adapt the
12 × 6 grid to your phone. Portrait and landscape layouts are supported. Smart Stack puts up to 12 widgets in one slot.

| Home | AI sessions |
|---|---|
| ![Clock, weather, media and PC metrics](docs/screenshots/home.png) | ![Coding sessions and GitHub activity](docs/screenshots/work.png) |
| **System** | **Layout editor** |
| ![CPU, GPU, memory and network charts](docs/screenshots/system.png) | ![Pages and widget settings in the visual editor](docs/screenshots/settings-editor.png) |

Screenshots use demo data. [Browse the template gallery and widgets](docs/GUIDE.md#pages--templates).
Change fonts, size, spacing, corners and surfaces globally or for one page or widget with the [appearance guide](docs/APPEARANCE.md).

## Platform support

| | Windows | Linux | macOS |
|---|---|---|---|
| Release builds | x64 | x64 / ARM64, glibc | Apple silicon / Intel |
| CPU, RAM, disks, network, processes | ✓ | ✓ | ✓ |
| GPU data | Windows counters; NVIDIA via `nvidia-smi`; extra sensors via [LibreHardwareMonitor](docs/SETUP.md#librehardwaremonitor-on-windows) | NVIDIA / AMD; Intel clock | Apple silicon, when exposed by macOS |
| Media | System media sessions | `playerctl` | `nowplaying-cli`; Spotify / Music fallback |
| Volume | Native | `wpctl` / `pactl` | System output; availability varies by device |
| Agent interface | Tray icon + browser settings | Browser settings | Browser settings |

Widgets depend on the host's hardware, installed tools and permissions. Advanced Control Deck features have
[their own platform requirements](docs/CONTROL-DECK.md). Windows on ARM requires Windows 11.
Musl Linux (such as Alpine) has no release build. See the [full compatibility table](docs/SETUP.md#what-works-where).

## Documentation

| Guide | Contents |
|---|---|
| [Installation and connections](docs/SETUP.md) | Setup options, warnings, manual and source installs, USB, Wi-Fi, Tailscale, updates, uninstall and troubleshooting |
| [User guide](docs/GUIDE.md) | Template gallery, widgets, AI integrations, editor, Claude Code prompts, webhooks and automation rules |
| [Appearance](docs/APPEARANCE.md) | Fonts, surfaces, presets, inheritance and live preview |
| [Control Deck](docs/CONTROL-DECK.md) | Audio, media, OBS, shortcuts, tasks, protocols, dependencies and platform limits |
| [Discord widget](docs/DISCORD.md) | Creating the Discord application, connecting it, controls and troubleshooting |
| [Development](docs/DEVELOPMENT.md) | Architecture, local demo, builds, tests, widget sources and isolated agent runs |
| [Contributing](CONTRIBUTING.md) | Contribution scope, review expectations, privacy and required checks |
| [Changelog](CHANGELOG.md) | Release history and unreleased changes |
| [Release checklist](docs/RELEASING.md) | Maintainer build, signing and publication workflow |

The [UMIDIGI BISON extras](extras/umidigi-bison) contain the reversible, no-root tune-up used on the original development phone.

## Community add-ons

Add-ons are written and maintained by their authors. PhoneBox doesn't review or ship them. They run with your own
rights on the computer and can change PhoneBox settings through `PUT /api/settings`, so read what an add-on does
before you install it.

| Add-on | What it does | What it sends outside the PC |
|---|---|---|
| [PhoneBox Games Tab](https://github.com/lucasaz/phonebox-games-tab) (Windows) | A Games page with live FPS, cover art and play time, through the push API and a Custom HTML widget | Store / Xbox apps' package names, with the Windows display language and region, to the Microsoft Store catalog (`displaycatalog.mp.microsoft.com`); Steam games' app IDs to the Steam store (`store.steampowered.com`), for the cover address; the phone loads cover images from Microsoft's image servers and from Steam's, whose URL contains the game's Steam app ID |
| [PhoneBox for GNOME](https://github.com/Gabrielmororo180/phonebox-gnome) (Linux, GNOME) | CPU and the Claude session quota in the GNOME top bar; a click opens the panel, with page tabs, right below it. Also works as a desktop widget | Nothing of its own; the panel it opens makes the same requests as on the phone, such as the weather from `api.open-meteo.com` (see [PRIVACY.md](PRIVACY.md)) |
| [Phonebox Keyboard Addon](https://github.com/Ultraalmir/Keyboard-Addon-for-PhoneBox) (Windows) | Global keyboard shortcuts for direct page navigation, plus Next / Previous controls and a tray settings panel | Nothing; it only calls the local agent on `127.0.0.1`|

## Security & privacy

**Native Mac app:** Wi-Fi access, Claude quotas, approvals, the calendar and the iTunes cover search are off until you turn them
on. Wi-Fi opens port 8766 on every interface, with TLS, a pinned certificate and a paired key. Shortcuts run by ID, never
through a shell, and their commands stay on the Mac.

**Agent (Windows build and original):** The desktop settings server listens on `127.0.0.1:8765`. USB reaches the agent through `adb reverse` on a loopback
port of its own, over TLS pinned like Wi-Fi, with a key the phone app makes and the agent reads over adb.
Optional Wi-Fi uses HTTPS on port 8766 with a pinned certificate and a paired key. Settings and pairing endpoints
stay local. The phone requests configured actions by ID; commands and integration credentials stay on the computer.
Spotify's sign-in tokens stay on the computer too; the phone gets only song names, artists and cover addresses on
Spotify's image servers, which it loads itself.

PhoneBox has no telemetry, analytics or accounts of its own. Optional widgets and integrations contact external
services for weather, quotas, GitHub and other data, and the agent checks GitHub for updates.
Supported public feeds can fall back through the agent over USB when the phone has no internet.
The [privacy policy](PRIVACY.md) lists outbound connections and how to disable them.
Read the [security details](docs/GUIDE.md#security--privacy). To report a vulnerability, follow [SECURITY.md](SECURITY.md).

## Development

The native Mac app is a Swift package in [macos](macos); `macos/build-app.sh` builds it and runs its self-test.
The original agent uses **.NET 10**; the Android app uses **Kotlin and a WebView** with plain JavaScript widgets. The
optional iOS app is SwiftUI + `WKWebView` and reuses the Android panel assets; see
[ios/PhoneBox/README.md](ios/PhoneBox/README.md).
For Android builds, install **JDK 17** and **Android SDK Platform 35** (the SDK the app is built with; the app itself
runs on Android 5.0, API 21, and later).
On Windows, `scripts/install.ps1` publishes the agent into `%LOCALAPPDATA%\PhoneBox\app` and restarts it; with
`-Apk -Serial <id>` it also builds the APK when its sources changed and installs it on that phone.
Preview the panel and editor from source with Python 3, using simulated data:

```sh
python tools/demo-server.py
```

Open <http://127.0.0.1:8790/panel/> or <http://127.0.0.1:8790/settings/>.
See [development commands](docs/DEVELOPMENT.md#development) for running the agent, building the APK and testing changes.
Contributions are welcome; start with [CONTRIBUTING.md](CONTRIBUTING.md).

## Code signing policy

This repository's Windows releases (`win-v…`) are not signed, and its Mac app has an ad-hoc signature. The policy below
is the original project's, for the releases of [ersinkoc/phonebox](https://github.com/ersinkoc/phonebox).

Free code signing provided by [SignPath.io](https://about.signpath.io/), certificate by
[SignPath Foundation](https://signpath.org/).

- **Windows agent:** SignPath Foundation accepted the project and a test-signed build passed; releases stay unsigned
  until the Foundation's release certificate is issued.
  The intended signing target is `PhoneBoxAgent.exe` in the `win-x64` and `win-arm64` release zips, built by the
  [release workflow](.github/workflows/release.yml). Every signing request requires manual approval.
  Bundled runtime and library notices are in [THIRD-PARTY-NOTICES.txt](agent/PhoneBox.Agent/THIRD-PARTY-NOTICES.txt).
- **Android app:** release APKs use the project's own signing key, independently of SignPath.
- **Team roles:** committer, reviewer and signing approver: [ersinkoc](https://github.com/ersinkoc).
  Pull requests from other contributors are reviewed before merging.
- **Privacy:** see the [privacy policy](PRIVACY.md).

## Thanks

People who tested PhoneBox on their own hardware:

- [anandyakshit](https://github.com/anandyakshit): Android 7 support, on an Android 7.1.1 phone ([#73](https://github.com/ersinkoc/phonebox/issues/73)).

## Sponsor

<!-- sponsor: WrongStack -->
<p align="center">
  <a href="https://wrongstack.com">
    <img src="docs/sponsors/wrongstack.svg" width="900" alt="Sponsored by WrongStack — open-source AI coding with durable memory and multi-agent workflows. Explore wrongstack.com.">
  </a>
</p>
<p align="center">
  <strong>Supported by <a href="https://wrongstack.com">WrongStack</a></strong> ·
  An open-source AI coding agent that remembers your codebase.<br>
  <a href="https://wrongstack.com"><strong>Explore WrongStack →</strong></a> ·
  <a href="https://github.com/wrongstack/wrongstack"><strong>View on GitHub &amp; give it a star ★</strong></a>
</p>
<!-- /sponsor: WrongStack -->

## Star History

<a href="https://www.star-history.com/#ersinkoc/phonebox&Date">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://api.star-history.com/svg?repos=ersinkoc/phonebox&type=Date&theme=dark">
    <source media="(prefers-color-scheme: light)" srcset="https://api.star-history.com/svg?repos=ersinkoc/phonebox&type=Date">
    <img alt="Star history of ersinkoc/phonebox" src="https://api.star-history.com/svg?repos=ersinkoc/phonebox&type=Date">
  </picture>
</a>

## License

[MIT](LICENSE)
