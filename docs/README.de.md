<p align="center"><img src="../agent/PhoneBox.Agent/phonebox.ico" width="72" alt="PhoneBox-Symbol"></p>

<h1 align="center">PhoneBox</h1>

<p align="center">
  <a href="../README.md">English</a> ·
  <a href="README.tr.md">Türkçe</a> ·
  <b>Deutsch</b> ·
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
  <a href="README.zh-Hant.md">中文（繁體）</a>
</p>

<p align="center"><b>Verwandle ein iPad, ein iPhone oder ein altes Android-Smartphone in ein Schreibtisch-Panel für deinen Mac.</b><br>
Mac-Statistiken, Claude-Code-Sitzungen und -Kontingente, Musik und Touch-Steuerung über WLAN oder USB.</p>

<p align="center"><a href="https://github.com/Radux04/PhoneBox/releases"><b>Für Mac herunterladen</b></a></p>

<p align="center">
  <a href="https://github.com/Radux04/PhoneBox/actions/workflows/build.yml"><img src="https://github.com/Radux04/PhoneBox/actions/workflows/build.yml/badge.svg" alt="build"></a>
  <img src="https://img.shields.io/badge/macOS-15%2B-000000" alt="macOS 15+">
  <img src="https://img.shields.io/badge/iOS%20%C2%B7%20iPadOS-15%2B-000000" alt="iOS / iPadOS 15+">
  <img src="https://img.shields.io/badge/Android-5%2B-3ddc84" alt="Android 5+">
  <a href="../LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue" alt="MIT"></a>
</p>

<p align="center"><img src="screenshots/ipad.jpg" width="900" alt="Das Panel auf einem iPad. Der Name des Macs ist unkenntlich gemacht."><br>
<sub>Das Panel auf einem iPad. Der Name des Macs ist unkenntlich gemacht.</sub></p>

Dieses Repository basiert auf [ersinkoc/phonebox](https://github.com/ersinkoc/phonebox). Es ergänzt eine native Mac-App, ein iPad-Layout und einen macOS-Look für das Panel.

## Neu in diesem Projekt

- **Native Mac-App** in der Menüleiste, in Swift: Seiteneditor mit Live-Vorschau, eigene Seiten für Telefon (12 × 6) und iPad (12 × 10), signierte Updates. Die Oberfläche ist auf Italienisch.
- **macOS-Design:** schwarzer Hintergrund und Kacheln im Liquid-Glass-Stil, nur während ein Mac verbunden ist.
- **Dock:** die offenen Apps des Macs; ein Punkt markiert die vorderste, ein Tippen holt eine App nach vorn.
- **Musik und Spotify** mit Covern und Lautstärke. Auf iPad und iPhone ähnelt die Steuerung Apple Music, mit senkrechter Lautstärke und einstellbarer Größe.
- **Claude Code:** Kontingente, laufende Sitzungen und Berechtigungsanfragen, die du am Panel beantwortest.
- **Folgt dem Bildschirm des Macs:** Das Panel wird mit ihm dunkel und wieder hell (anfangs aus).

## Installation auf dem Mac

1. Du brauchst **macOS 15 oder neuer**. Lade die Zip-Datei aus den [GitHub Releases](https://github.com/Radux04/PhoneBox/releases) und prüfe ihren SHA-256.
2. Entpacke sie, verschiebe **PhoneBox Native.app** in den Ordner „Programme“ und öffne sie.
3. Die App ist **nicht notarisiert**: Erlaube sie unter **Systemeinstellungen › Datenschutz & Sicherheit › Dennoch öffnen**. Die Intel-Version wurde nie ausgeführt.

- **iPad oder iPhone:** Baue die App mit Xcode ([ios/PhoneBox](../ios/PhoneBox/README.md)). Schalte in den Einstellungen der Mac-App **Consenti il collegamento via Wi-Fi** ein, wähle **Associa un dispositivo…** und scanne den Code.
- **Android:** Installiere adb, aktiviere USB-Debugging und schließe das Kabel an. Baue die App für die neuen Funktionen aus diesen Quellen.

Mit einem kostenlosen Apple-Entwicklerkonto muss die iOS-App alle 7 Tage neu installiert werden.

Die Mac-App bietet Docker, OBS, Home Assistant, Discord und andere Integrationen des ursprünglichen Agenten noch nicht.

## Ursprünglicher Agent (Windows, Linux, macOS)

Ab hier wird das ursprüngliche Projekt beschrieben. Seine Befehle installieren dessen Versionen, ohne die oben genannten Funktionen.

<p align="center"><img src="hero-0.6.png" width="900" alt="PhoneBox auf drei Smartphones mit Automatisierungs-, Start- und Planerseiten"><br>
<sub>Beispiellayouts mit Demodaten.</sub></p>

PhoneBox verbindet eine Vollbild-**Android-App** mit einem schlanken **Desktop-Agenten**. Gestalte dein Panel im browserbasierten visuellen Editor: **123 Widgets**, **30 Vorlagen**, mehrere Seiten und Live-Vorschau. Verbinde mehrere Telefone mit eigenen Layouts oder wechsle mit einem Telefon zwischen gekoppelten Computern.

## Funktionen

| Einsatzbereich | Anzeige auf dem Telefon |
|---|---|
| **PC-Überwachung** | CPU, GPU, RAM, Laufwerke, Netzwerk und Ping; Diagramme, GPU-Details und Prozesssteuerung |
| **KI-Coding** | Kontingente für Claude, Codex und Antigravity, Reset-Zeiten und Verbrauchsprognosen; lokale Claude-Code- und Codex-Sitzungen; GitHub-Reviews und CI-Status |
| **Touch-Steuerung** | App- und URL-Verknüpfungen, Tastenkombinationen und Makros; App-Audio, Mikrofon, Medien, OBS und Systemsteuerung über [Control Deck](CONTROL-DECK.md) |
| **Alltag** | Aktuelle Wiedergabe, Internetradio, Uhren, Wetter, Kalender, Notizen, Checklisten, Pomodoro und Timer |
| **Automatisierung** | Webhook-Werte und Benachrichtigungen, Home-Assistant-Steuerung und Regeln, die auf PC-Aktivität reagieren |

## Schnellstart

Du benötigst ein **Android-5+-Smartphone** (Android 6 oder neuer empfohlen) und einen unterstützten Computer. USB nutzt Datenkabel und USB-Debugging; WLAN-Kopplung funktioniert ohne beides. Release-Agenten enthalten .NET.

### 1. Desktop-Agent installieren

**Windows 10/11 x64** — in ein normales PowerShell-Fenster einfügen:

```powershell
irm https://raw.githubusercontent.com/ersinkoc/phonebox/main/setup.ps1 | iex
```

**Linux oder macOS** — als eigener Benutzer ausführen:

```sh
curl -fsSL https://raw.githubusercontent.com/ersinkoc/phonebox/main/setup.sh | bash
```

Das Setup lädt das neueste Release herunter, prüft die SHA-256-Prüfsumme und öffnet die Einstellungen unter <http://127.0.0.1:8765>. Skripte vorab prüfen: [Windows](../setup.ps1) · [Linux/macOS](../setup.sh) · [Installationsanleitung](SETUP.md).

### 2. Telefon verbinden

| USB | Nur WLAN |
|---|---|
| **Entwickleroptionen → USB-Debugging** aktivieren, Datenkabel anschließen und Autorisierung bestätigen. | APK aus dem [neuesten Release](https://github.com/ersinkoc/phonebox/releases/latest) installieren, **Einstellungen → Allgemein → WLAN & Tailscale** aktivieren und QR-Code scannen. |

### 3. Anpassen

Öffne <http://127.0.0.1:8765>, wähle unter **Seiten** eine Vorlage, ordne Widgets im 12×6-Raster an und klicke auf **Speichern**.

## Dokumentation

| Leitfaden | Inhalt |
|---|---|
| [Installation & Verbindungen](SETUP.md) | Setup-Optionen, USB, WLAN, Tailscale, Updates, Deinstallation |
| [Benutzerhandbuch](GUIDE.md) | Vorlagen, Widgets, KI-Integrationen, Editor, Webhooks und Regeln |
| [Erscheinungsbild](APPEARANCE.md) | Schriftarten, Oberflächen, Voreinstellungen und Live-Vorschau |
| [Control Deck](CONTROL-DECK.md) | Audio, Medien, OBS, Verknüpfungen, Aufgaben und Systemlimits |
| [Entwicklung](DEVELOPMENT.md) | Architektur, lokale Demo, Builds und Tests |
| [Mitwirken](../CONTRIBUTING.md) | Beitragsrichtlinien und Datenschutz |
| [Änderungsprotokoll](../CHANGELOG.md) | Versionsverlauf |

## Sicherheit & Datenschutz

Der Einstellungsserver läuft lokal auf `127.0.0.1:8765` (USB über `adb reverse`, WLAN über HTTPS Port 8766 mit gepinntem Zertifikat). PhoneBox hat keine eigene Telemetrie oder Konten. Siehe [Datenschutzrichtlinie](../PRIVACY.md) und [SECURITY.md](../SECURITY.md).

## Lizenz

[MIT](../LICENSE)
