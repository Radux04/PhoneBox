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

<p align="center"><b>Turn an iPad, an iPhone or an old Android phone into a desk panel for your Mac.</b><br>
Mac stats, Claude Code sessions and quotas, music and touch controls, over Wi-Fi or USB.<br>
No root, PhoneBox account or cloud service required.</p>

<p align="center">
  <a href="https://github.com/Radux04/PhoneBox/releases"><b>Download for Mac</b></a> ·
  <a href="#quick-start"><b>Quick start</b></a> ·
  <a href="#windows-and-linux"><b>Windows and Linux</b></a>
</p>

<p align="center">
  <a href="https://github.com/Radux04/PhoneBox/actions/workflows/build.yml"><img src="https://github.com/Radux04/PhoneBox/actions/workflows/build.yml/badge.svg" alt="Build status"></a>
  <img src="https://img.shields.io/badge/macOS-15%2B-000000" alt="macOS 15+">
  <img src="https://img.shields.io/badge/iOS%20%C2%B7%20iPadOS-15%2B-000000" alt="iOS and iPadOS 15+">
  <img src="https://img.shields.io/badge/Android-5%2B-3ddc84" alt="Android 5+">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue" alt="MIT license"></a>
</p>

<p align="center"><img src="docs/screenshots/ipad.jpg" width="900" alt="PhoneBox on an iPad with the macOS theme: clock, Claude quotas, CPU and RAM, sessions, music controls, Dock and app shortcuts"><br>
<sub>The panel on an iPad, with the Mac's name blurred.</sub></p>

This repository is based on [ersinkoc/phonebox](https://github.com/ersinkoc/phonebox). It adds a **native Mac app**, an
**iPad layout** and a **macOS look** for the panel, and keeps the original agent for Windows, Linux and macOS with its
**143 widgets** and **30 templates**.

## What is new here

### A native Mac app

- A small menu bar app in Swift that replaces the .NET agent on the Mac. Its interface is in Italian.
- **Page editor with a live preview:** drag and resize widgets, with separate pages for a phone (12 × 6) and an iPad (12 × 10).
- **Settings window:** page order, panel theme, shortcuts, pairing, quotas, approvals, calendar and album art.
- **Signed updates:** it installs a package only if the release key signed it.
- **Little background work:** readings stop while no panel is connected. With one iPad and Music playing, on an M1, the app used 2.1% of one core (one 60-second measurement).

### A panel that looks at home next to a Mac

- **macOS theme:** black background and Liquid Glass-style tiles, shown only while a Mac is connected.
- **Dock widget:** the Mac's open apps with their icons. A dot marks the app in front, and a tap brings an app forward.
- **Shortcuts with real app icons**, and options for the text and icon size.
- **Music and Spotify** with cover art, seeking and volume. Missing covers can be looked up on iTunes (off by default).
- **Claude Code:** quotas with reset times and forecasts, running sessions, and permission prompts answered from the panel.
- **Follow the Mac's screen:** the panel goes dark when the Mac locks, sleeps or starts its screen saver, and lights up again after (off by default).

### iPad and iPhone

- **Music controls like Apple's Music:** centred transport buttons, an upright volume bar, the system's own icons and press animations. The buttons' size is an option of the widget.
- **No toolbar on the iPad:** the page dots have a strip of their own at the top.

## Quick start

You need a **Mac with macOS 15 or later** and an iPad, iPhone or Android phone.

### 1. Install the Mac app

1. Download the zip from the [releases](https://github.com/Radux04/PhoneBox/releases) and check its SHA-256.
2. Unzip it, move **PhoneBox Native.app** to Applications and open it.
3. The app is **not notarized** (ad-hoc signature), so macOS blocks it at first. Allow it in **System Settings › Privacy & Security › Open Anyway**.

The Intel build is compiled but has never been run. To build from source, with the Xcode command line tools:

```sh
macos/build-app.sh
open "dist/PhoneBox Native.app"
```

### 2. Connect a device

| iPad or iPhone | Android phone |
|---|---|
| Build the app with Xcode: see [ios/PhoneBox](ios/PhoneBox/README.md). It has no releases. | Install [adb](https://developer.android.com/tools/adb) (`brew install --cask android-platform-tools`). Build the app from this repository's sources to get the new panel features. |
| In the Mac app's settings, turn on **Consenti il collegamento via Wi-Fi** (allow Wi-Fi), choose **Associa un dispositivo…** (pair a device) and scan the code. | Turn on **Developer options → USB debugging**, connect a data cable and accept the prompt on the phone. Wi-Fi pairing works too. |

With a free Apple developer account, an app installed on an iPad or iPhone stops opening after 7 days and has to be installed again.

### 3. Make it yours

In the menu bar, open **PhoneBox › Gestore pagine…** (page manager), choose the phone or the iPad, add widgets and save.

### What the Mac app does not do yet

Docker, OBS, Home Assistant, Discord and the other integrations below belong to the .NET agent. The Mac app offers
only the widgets it can feed. Use one of the two on a Mac.

## Windows and Linux

**Windows with this repository's features** (Dock widget, Windows 11 theme, settings window, following the PC's screen):
download `PhoneBox-<version>-win-x64-setup.exe` from the [releases](https://github.com/Radux04/PhoneBox/releases) tagged
`win-v…` and run it. It installs for the current user, without administrator rights. The exe is not signed, so SmartScreen
may ask first (**More info › Run anyway**).

The original agent also runs on macOS. It is maintained in [ersinkoc/phonebox](https://github.com/ersinkoc/phonebox), and
these commands install that project's releases, without the features above.

**Windows 10/11 x64 or Windows 11 ARM64**, in a normal PowerShell window:

```powershell
irm https://raw.githubusercontent.com/ersinkoc/phonebox/main/setup.ps1 | iex
```

**Linux or macOS**, as your own user:

```sh
curl -fsSL https://raw.githubusercontent.com/ersinkoc/phonebox/main/setup.sh | bash
```

Read the scripts before running them: [Windows](setup.ps1) · [Linux/macOS](setup.sh). The
[installation guide](docs/SETUP.md) covers options, other ways to install, Wi-Fi, Tailscale and troubleshooting.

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

**Original agent:** The desktop settings server listens on `127.0.0.1:8765`. USB reaches the agent through `adb reverse` on a loopback
port of its own, over TLS pinned like Wi-Fi, with a key the phone app makes and the agent reads over adb.
Optional Wi-Fi uses HTTPS on port 8766 with a pinned certificate and a paired key. Settings and pairing endpoints
stay local. The phone requests configured actions by ID; commands and integration credentials stay on the computer.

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
Preview the panel and editor from source with Python 3, using simulated data:

```sh
python tools/demo-server.py
```

Open <http://127.0.0.1:8790/panel/> or <http://127.0.0.1:8790/settings/>.
See [development commands](docs/DEVELOPMENT.md#development) for running the agent, building the APK and testing changes.
Contributions are welcome; start with [CONTRIBUTING.md](CONTRIBUTING.md).

## Code signing policy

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
