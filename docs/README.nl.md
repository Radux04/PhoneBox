<p align="center"><img src="../agent/PhoneBox.Agent/phonebox.ico" width="72" alt="PhoneBox-pictogram"></p>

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
  <b>Nederlands</b> ·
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
  <a href="README.zh-Hant.md">中文（繁體）</a>
</p>

<p align="center"><b>Maak van een iPad, iPhone of oude Android-telefoon een bureaupaneel voor je Mac.</b><br>
Mac-statistieken, Claude Code-sessies en -quota, muziek en aanraakbediening via wifi of USB.</p>

<p align="center"><a href="https://github.com/Radux04/PhoneBox/releases"><b>Downloaden voor Mac</b></a></p>

<p align="center">
  <a href="https://github.com/Radux04/PhoneBox/actions/workflows/build.yml"><img src="https://github.com/Radux04/PhoneBox/actions/workflows/build.yml/badge.svg" alt="build"></a>
  <img src="https://img.shields.io/badge/macOS-15%2B-000000" alt="macOS 15+">
  <img src="https://img.shields.io/badge/iOS%20%C2%B7%20iPadOS-15%2B-000000" alt="iOS / iPadOS 15+">
  <img src="https://img.shields.io/badge/Android-5%2B-3ddc84" alt="Android 5+">
  <a href="../LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue" alt="MIT"></a>
</p>

<p align="center"><img src="screenshots/ipad.jpg" width="900" alt="Het paneel op een iPad. De naam van de Mac is vervaagd."><br>
<sub>Het paneel op een iPad. De naam van de Mac is vervaagd.</sub></p>

Deze repository is gebaseerd op [ersinkoc/phonebox](https://github.com/ersinkoc/phonebox). Ze voegt een native Mac-app, een iPad-indeling en een macOS-uiterlijk voor het paneel toe.

## Nieuw

- **Native Mac-app** in de menubalk, in Swift: pagina-editor met live voorbeeld, eigen pagina's voor telefoon (12 × 6) en iPad (12 × 10), ondertekende updates. De interface is in het Italiaans.
- **macOS-thema:** zwarte achtergrond en tegels in Liquid Glass-stijl, alleen zolang een Mac verbonden is.
- **Dock:** de geopende apps van de Mac; een punt markeert de voorste en een tik haalt een app naar voren.
- **Muziek en Spotify** met hoezen en volume. Op iPad en iPhone lijkt de bediening op Apple Music, met verticaal volume en instelbare grootte.
- **Claude Code:** quota, lopende sessies en toestemmingsverzoeken die je op het paneel beantwoordt.
- **Volgt het scherm van de Mac:** het paneel gaat mee uit en weer aan (standaard uit).

## Installatie op de Mac

1. Je hebt **macOS 15 of nieuwer** nodig. Download de zip van de [GitHub Releases](https://github.com/Radux04/PhoneBox/releases) en controleer de SHA-256.
2. Pak hem uit, zet **PhoneBox Native.app** in Apps en open de app.
3. De app is **niet genotariseerd**: sta hem toe in **Systeeminstellingen › Privacy en beveiliging › Open toch**. De Intel-versie is nooit uitgevoerd.

- **iPad of iPhone:** bouw de app met Xcode ([ios/PhoneBox](../ios/PhoneBox/README.md)). Zet in de instellingen van de Mac-app **Consenti il collegamento via Wi-Fi** aan, kies **Associa un dispositivo…** en scan de code.
- **Android:** installeer adb, zet USB-foutopsporing aan en sluit de kabel aan. Bouw de app uit deze broncode voor de nieuwe functies.

Met een gratis Apple-ontwikkelaarsaccount moet de iOS-app elke 7 dagen opnieuw worden geïnstalleerd.

De Mac-app heeft nog geen Docker, OBS, Home Assistant, Discord en andere integraties van de oorspronkelijke agent.

## Oorspronkelijke agent (Windows, Linux, macOS)

Vanaf hier wordt het oorspronkelijke project beschreven. De opdrachten installeren de versies daarvan, zonder de functies hierboven.

<p align="center"><img src="hero-0.6.png" width="900" alt="PhoneBox op drie telefoons"><br>
<sub>Voorbeeldindelingen met demogegevens.</sub></p>

PhoneBox koppelt een schermvullende **Android-app** aan een lichte **desktop-agent**. Ontwerp je paneel in de visuele editor in je browser: **124 widgets**, **30 sjablonen**, meerdere pagina's en een live voorbeeld.

## Wat je kunt doen

| Gebruik | Wat er op de telefoon verschijnt |
|---|---|
| **Pc-monitoring** | CPU, GPU, RAM, schijven, netwerk en ping; grafieken, GPU-details en procesbeheer |
| **AI-coderen** | Claude-, Codex- en Antigravity-quota; lokale Claude Code- en Codex-sessies; GitHub-reviews en CI-status |
| **Aanraakbediening** | App- en URL-snelkoppelingen, macro's; audio, microfoon, media, OBS en systeem via [Control Deck](CONTROL-DECK.md) |
| **Dagelijks gebruik** | Nu aan het spelen, internetradio, klokken, weer, agenda's, notities, checklijsten, pomodoro en timers |
| **Automatisering** | Webhooks, meldingen, Home Assistant en reactieve regels |

## Snelstart

### 1. Desktop-agent installeren

**Windows 10/11 x64** (PowerShell):

```powershell
irm https://raw.githubusercontent.com/ersinkoc/phonebox/main/setup.ps1 | iex
```

**Linux of macOS**:

```sh
curl -fsSL https://raw.githubusercontent.com/ersinkoc/phonebox/main/setup.sh | bash
```

De instellingen openen op <http://127.0.0.1:8765>. Zie de [installatiehandleiding](SETUP.md).

### 2. Telefoon verbinden

| USB | Alleen Wi-Fi |
|---|---|
| Schakel **Opties voor ontwikkelaars → USB-foutopsporing** in en sluit de kabel aan. | Installeer de APK van de [nieuwste release](https://github.com/ersinkoc/phonebox/releases/latest), schakel **Wi-Fi & Tailscale** in en scan de QR-code. |

### 3. Aanpassen

Open <http://127.0.0.1:8765>, kies een sjabloon onder **Pagina's**, plaats widgets op het 12×6-raster en klik op **Opslaan**.

## Documentatie

| Gids | Inhoud |
|---|---|
| [Installatie en verbindingen](SETUP.md) | Opties, USB, Wi-Fi, Tailscale, updates en probleemoplossing |
| [Gebruikershandleiding](GUIDE.md) | Sjablonen, widgets, AI-integraties, editor, webhooks en regels |
| [Weergave](APPEARANCE.md) | Lettertypen, oppervlakken, voorinstellingen en voorbeeld |
| [Control Deck](CONTROL-DECK.md) | Audio, media, OBS, snelkoppelingen en taken |
| [Ontwikkeling](DEVELOPMENT.md) | Architectuur, lokale demo, builds en tests |
| [Privacy](../PRIVACY.md) | Uitgaande verbindingen en beveiliging |

## Licentie

[MIT](../LICENSE)
