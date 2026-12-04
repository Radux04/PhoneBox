<p align="center"><img src="../agent/PhoneBox.Agent/phonebox.ico" width="72" alt="Icona PhoneBox"></p>

<h1 align="center">PhoneBox</h1>

<p align="center">
  <a href="../README.md">English</a> ·
  <a href="README.tr.md">Türkçe</a> ·
  <a href="README.de.md">Deutsch</a> ·
  <a href="README.fr.md">Français</a> ·
  <a href="README.es.md">Español</a> ·
  <b>Italiano</b> ·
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

<p align="center"><b>Trasforma un iPad, un iPhone o un vecchio Android in un pannello da scrivania per il tuo Mac.</b><br>
Statistiche del Mac, sessioni e quote di Claude Code, musica e controlli touch via Wi-Fi o USB.</p>

<p align="center"><a href="https://github.com/Radux04/PhoneBox/releases"><b>Scarica per Mac</b></a></p>

<p align="center">
  <a href="https://github.com/Radux04/PhoneBox/actions/workflows/build.yml"><img src="https://github.com/Radux04/PhoneBox/actions/workflows/build.yml/badge.svg" alt="build"></a>
  <img src="https://img.shields.io/badge/macOS-15%2B-000000" alt="macOS 15+">
  <img src="https://img.shields.io/badge/iOS%20%C2%B7%20iPadOS-15%2B-000000" alt="iOS / iPadOS 15+">
  <img src="https://img.shields.io/badge/Android-5%2B-3ddc84" alt="Android 5+">
  <a href="../LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue" alt="MIT"></a>
</p>

<p align="center"><img src="screenshots/ipad.jpg" width="900" alt="Il pannello su un iPad. Il nome del Mac è sfocato."><br>
<sub>Il pannello su un iPad. Il nome del Mac è sfocato.</sub></p>

Questo repository si basa su [ersinkoc/phonebox](https://github.com/ersinkoc/phonebox). Aggiunge un'app Mac nativa, un layout per iPad e un aspetto macOS per il pannello.

## Novità

- **App Mac nativa** nella barra dei menu, in Swift: editor delle pagine con anteprima live, pagine separate per telefono (12 × 6) e iPad (12 × 10), aggiornamenti firmati. L'interfaccia è in italiano.
- **Tema macOS:** sfondo nero e riquadri in stile Liquid Glass, solo mentre è collegato un Mac.
- **Dock:** le app aperte sul Mac; un punto indica quella in primo piano e un tocco porta un'app davanti.
- **Musica e Spotify** con copertine e volume. Su iPad e iPhone i controlli somigliano ad Apple Music, con volume verticale e dimensione regolabile.
- **Claude Code:** quote, sessioni in corso e richieste di permesso a cui rispondere dal pannello.
- **Segue lo schermo del Mac:** il pannello si spegne e si riaccende con lui (disattivato all'inizio).

## Installazione su Mac

1. Serve **macOS 15 o successivo**. Scarica lo zip dalle [GitHub Releases](https://github.com/Radux04/PhoneBox/releases) e controlla lo SHA-256.
2. Decomprimi, sposta **PhoneBox Native.app** in Applicazioni e aprila.
3. L'app **non è notarizzata**: consentila in **Impostazioni di Sistema › Privacy e sicurezza › Apri comunque**. La versione Intel non è mai stata provata.

- **iPad o iPhone:** compila l'app con Xcode ([ios/PhoneBox](../ios/PhoneBox/README.md)). Nelle impostazioni dell'app Mac attiva **Consenti il collegamento via Wi-Fi**, scegli **Associa un dispositivo…** e inquadra il codice.
- **Android:** installa adb, attiva il debug USB e collega il cavo. Per le funzioni nuove compila l'app da questi sorgenti.

Con un account sviluppatore Apple gratuito l'app iOS va reinstallata ogni 7 giorni.

L'app Mac non ha ancora Docker, OBS, Home Assistant, Discord e altre integrazioni dell'agente originale.

## Agente originale (Windows, Linux, macOS)

Da qui in poi è descritto il progetto originale. I suoi comandi installano le sue versioni, senza le funzioni elencate sopra.

<p align="center"><img src="hero-0.6.png" width="900" alt="PhoneBox su tre telefoni"><br>
<sub>Layout di esempio con dati dimostrativi.</sub></p>

PhoneBox abbina un'**app Android** a schermo intero a un piccolo **agente desktop**. Progetta il tuo pannello nell'editor visivo browser: **124 widget**, **30 modelli**, più pagine e anteprima live.

## Cosa puoi fare

| Utilizzo | Cosa appare sul telefono |
|---|---|
| **Monitoraggio PC** | CPU, GPU, RAM, dischi, rete e ping; grafici, dettagli GPU e gestione processi |
| **Coding IA** | Quote Claude, Codex e Antigravity; sessioni locali Claude Code e Codex; review GitHub e stato CI |
| **Controlli touch** | Scorciatoie app e URL, macro; audio, microfono, media, OBS e sistema tramite [Control Deck](CONTROL-DECK.md) |
| **Uso quotidiano** | In riproduzione, radio internet, orologi, meteo, calendari, note, liste, pomodoro e timer |
| **Automazione** | Webhook, notifiche, Home Assistant e regole reattive |

## Avvio rapido

### 1. Installa l'agente desktop

**Windows 10/11 x64** (PowerShell):

```powershell
irm https://raw.githubusercontent.com/ersinkoc/phonebox/main/setup.ps1 | iex
```

**Linux o macOS**:

```sh
curl -fsSL https://raw.githubusercontent.com/ersinkoc/phonebox/main/setup.sh | bash
```

Le impostazioni si aprono su <http://127.0.0.1:8765>. Vedi la [guida all'installazione](SETUP.md).

### 2. Collega il telefono

| USB | Solo Wi-Fi |
|---|---|
| Abilita **Opzioni sviluppatore → Debug USB** e collega il cavo. | Installa l'APK dall'[ultima versione](https://github.com/ersinkoc/phonebox/releases/latest), attiva **Wi-Fi & Tailscale** e scansiona il codice QR. |

### 3. Personalizza

Apri <http://127.0.0.1:8765>, scegli un modello in **Pagine**, disponi i widget sulla griglia 12×6 e clicca su **Salva**.

## Documentazione

| Guida | Contenuto |
|---|---|
| [Installazione e connessioni](SETUP.md) | Opzioni, USB, Wi-Fi, Tailscale, aggiornamenti e risoluzione problemi |
| [Guida utente](GUIDE.md) | Modelli, widget, integrazioni IA, editor, webhook e regole |
| [Aspetto](APPEARANCE.md) | Font, superfici, preimpostazioni e anteprima |
| [Control Deck](CONTROL-DECK.md) | Audio, media, OBS, scorciatoie e attività |
| [Sviluppo](DEVELOPMENT.md) | Architettura, demo locale, build e test |
| [Privacy](../PRIVACY.md) | Connessioni in uscita e sicurezza |

## Licenza

[MIT](../LICENSE)
