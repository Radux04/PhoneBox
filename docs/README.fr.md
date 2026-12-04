<p align="center"><img src="../agent/PhoneBox.Agent/phonebox.ico" width="72" alt="Icône PhoneBox"></p>

<h1 align="center">PhoneBox</h1>

<p align="center">
  <a href="../README.md">English</a> ·
  <a href="README.tr.md">Türkçe</a> ·
  <a href="README.de.md">Deutsch</a> ·
  <b>Français</b> ·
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

<p align="center"><b>Transformez un iPad, un iPhone ou un vieux téléphone Android en panneau de bureau pour votre Mac.</b><br>
Statistiques du Mac, sessions et quotas Claude Code, musique et commandes tactiles en Wi-Fi ou USB.</p>

<p align="center"><a href="https://github.com/Radux04/PhoneBox/releases"><b>Télécharger pour Mac</b></a></p>

<p align="center">
  <a href="https://github.com/Radux04/PhoneBox/actions/workflows/build.yml"><img src="https://github.com/Radux04/PhoneBox/actions/workflows/build.yml/badge.svg" alt="build"></a>
  <img src="https://img.shields.io/badge/macOS-15%2B-000000" alt="macOS 15+">
  <img src="https://img.shields.io/badge/iOS%20%C2%B7%20iPadOS-15%2B-000000" alt="iOS / iPadOS 15+">
  <img src="https://img.shields.io/badge/Android-5%2B-3ddc84" alt="Android 5+">
  <a href="../LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue" alt="MIT"></a>
</p>

<p align="center"><img src="screenshots/ipad.jpg" width="900" alt="Le panneau sur un iPad. Le nom du Mac est flouté."><br>
<sub>Le panneau sur un iPad. Le nom du Mac est flouté.</sub></p>

Ce dépôt est basé sur [ersinkoc/phonebox](https://github.com/ersinkoc/phonebox). Il ajoute une app Mac native, une disposition iPad et une apparence macOS pour le panneau.

## Nouveautés

- **App Mac native** dans la barre des menus, en Swift : éditeur de pages avec aperçu en direct, pages distinctes pour téléphone (12 × 6) et iPad (12 × 10), mises à jour signées. Son interface est en italien.
- **Thème macOS :** fond noir et tuiles de style Liquid Glass, uniquement lorsqu'un Mac est connecté.
- **Dock :** les apps ouvertes sur le Mac ; un point indique celle au premier plan et un appui fait passer une app devant.
- **Musique et Spotify** avec pochettes et volume. Sur iPad et iPhone, les commandes ressemblent à Apple Music, avec un volume vertical et une taille réglable.
- **Claude Code :** quotas, sessions en cours et demandes d'autorisation auxquelles répondre depuis le panneau.
- **Suit l'écran du Mac :** le panneau s'éteint et se rallume avec lui (désactivé au départ).

## Installation sur Mac

1. Il faut **macOS 15 ou version ultérieure**. Téléchargez le zip depuis les [GitHub Releases](https://github.com/Radux04/PhoneBox/releases) et vérifiez son SHA-256.
2. Décompressez-le, placez **PhoneBox Native.app** dans Applications et ouvrez-la.
3. L'app **n'est pas notariée** : autorisez-la dans **Réglages Système › Confidentialité et sécurité › Ouvrir quand même**. La version Intel n'a jamais été exécutée.

- **iPad ou iPhone :** compilez l'app avec Xcode ([ios/PhoneBox](../ios/PhoneBox/README.md)). Dans les réglages de l'app Mac, activez **Consenti il collegamento via Wi-Fi**, choisissez **Associa un dispositivo…** et scannez le code.
- **Android :** installez adb, activez le débogage USB et branchez le câble. Pour les nouveautés, compilez l'app depuis ces sources.

Avec un compte développeur Apple gratuit, l'app iOS doit être réinstallée tous les 7 jours.

L'app Mac n'offre pas encore Docker, OBS, Home Assistant, Discord ni d'autres intégrations de l'agent d'origine.

## Agent d'origine (Windows, Linux, macOS)

La suite décrit le projet d'origine. Ses commandes installent ses propres versions, sans les fonctions ci-dessus.

<p align="center"><img src="hero-0.6.png" width="900" alt="PhoneBox sur trois téléphones"><br>
<sub>Exemples de mises en page avec données de démonstration.</sub></p>

PhoneBox associe une **application Android** plein écran à un léger **agent de bureau**. Concevez votre panneau dans un éditeur visuel web : **124 widgets**, **30 modèles**, plusieurs pages et aperçu en direct.

## Ce que vous pouvez faire

| Usage | Ce qui s'affiche sur le téléphone |
|---|---|
| **Suivi PC** | CPU, GPU, RAM, disques, réseau et ping ; graphiques, détails GPU et gestion des processus |
| **Codage IA** | Quotas Claude, Codex et Antigravity, sessions locales Claude Code et Codex, revues GitHub et statut CI |
| **Commandes tactiles** | Raccourcis d'applications et URL, macros ; audio, micro, média, OBS et système via [Control Deck](CONTROL-DECK.md) |
| **Quotidien** | Lecture en cours, radio internet, horloges, météo, calendriers, notes, listes, pomodoro et minuteurs |
| **Automatisation** | Webhooks, notifications, Home Assistant et règles réactives |

## Démarrage rapide

### 1. Installer l'agent de bureau

**Windows 10/11 x64** (PowerShell) :

```powershell
irm https://raw.githubusercontent.com/ersinkoc/phonebox/main/setup.ps1 | iex
```

**Linux ou macOS** :

```sh
curl -fsSL https://raw.githubusercontent.com/ersinkoc/phonebox/main/setup.sh | bash
```

L'installation ouvre les paramètres sur <http://127.0.0.1:8765>. Voir le [guide d'installation](SETUP.md).

### 2. Connecter le téléphone

| USB | Wi-Fi uniquement |
|---|---|
| Activez **Options pour les développeurs → Débogage USB** et branchez le câble. | Installez l'APK depuis la [dernière version](https://github.com/ersinkoc/phonebox/releases/latest), activez **Wi-Fi & Tailscale** et scannez le QR code. |

### 3. Personnaliser

Ouvrez <http://127.0.0.1:8765>, choisissez un modèle sous **Pages**, disposez vos widgets sur la grille 12×6 et cliquez sur **Enregistrer**.

## Documentation

| Guide | Contenu |
|---|---|
| [Installation et connexions](SETUP.md) | Options, USB, Wi-Fi, Tailscale, mises à jour et dépannage |
| [Guide utilisateur](GUIDE.md) | Modèles, widgets, IA, éditeur, webhooks et règles |
| [Apparence](APPEARANCE.md) | Polices, surfaces, préréglages et aperçu |
| [Control Deck](CONTROL-DECK.md) | Audio, média, OBS, raccourcis et tâches |
| [Développement](DEVELOPMENT.md) | Architecture, démo locale, compilation et tests |
| [Confidentialité](../PRIVACY.md) | Connexions sortantes et sécurité |

## Licence

[MIT](../LICENSE)
