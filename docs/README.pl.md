<p align="center"><img src="../agent/PhoneBox.Agent/phonebox.ico" width="72" alt="Ikona PhoneBox"></p>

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
  <b>Polski</b> ·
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

<p align="center"><b>Zamień iPada, iPhone'a lub stary telefon z Androidem w panel biurkowy dla swojego Maca.</b><br>
Statystyki Maca, sesje i limity Claude Code, muzyka i sterowanie dotykowe przez Wi-Fi lub USB.</p>

<p align="center"><a href="https://github.com/Radux04/PhoneBox/releases"><b>Pobierz na Maca</b></a></p>

<p align="center">
  <a href="https://github.com/Radux04/PhoneBox/actions/workflows/build.yml"><img src="https://github.com/Radux04/PhoneBox/actions/workflows/build.yml/badge.svg" alt="build"></a>
  <img src="https://img.shields.io/badge/macOS-15%2B-000000" alt="macOS 15+">
  <img src="https://img.shields.io/badge/iOS%20%C2%B7%20iPadOS-15%2B-000000" alt="iOS / iPadOS 15+">
  <img src="https://img.shields.io/badge/Android-5%2B-3ddc84" alt="Android 5+">
  <a href="../LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue" alt="MIT"></a>
</p>

<p align="center"><img src="screenshots/ipad.jpg" width="900" alt="Panel na iPadzie. Nazwa Maca jest rozmyta."><br>
<sub>Panel na iPadzie. Nazwa Maca jest rozmyta.</sub></p>

To repozytorium bazuje na [ersinkoc/phonebox](https://github.com/ersinkoc/phonebox). Dodaje natywną aplikację na Maca, układ dla iPada i wygląd macOS dla panelu.

## Co nowego

- **Natywna aplikacja na Maca** na pasku menu, w Swifcie: edytor stron z podglądem na żywo, osobne strony dla telefonu (12 × 6) i iPada (12 × 10), podpisane aktualizacje. Interfejs jest po włosku.
- **Motyw macOS:** czarne tło i kafelki w stylu Liquid Glass, tylko gdy podłączony jest Mac.
- **Dock:** aplikacje otwarte na Macu; kropka oznacza aktywną, a dotknięcie przenosi aplikację na wierzch.
- **Muzyka i Spotify** z okładkami i głośnością. Na iPadzie i iPhonie sterowanie przypomina Apple Music, z pionową głośnością i regulowanym rozmiarem.
- **Claude Code:** limity, trwające sesje i prośby o zgodę, na które odpowiadasz z panelu.
- **Podąża za ekranem Maca:** panel gaśnie i zapala się razem z nim (domyślnie wyłączone).

## Instalacja na Macu

1. Wymagany jest **macOS 15 lub nowszy**. Pobierz plik zip z [GitHub Releases](https://github.com/Radux04/PhoneBox/releases) i sprawdź SHA-256.
2. Rozpakuj go, przenieś **PhoneBox Native.app** do Aplikacji i otwórz.
3. Aplikacja **nie jest notaryzowana**: zezwól na nią w **Ustawienia systemowe › Prywatność i ochrona › Otwórz mimo to**. Wersja Intel nigdy nie była uruchomiona.

- **iPad lub iPhone:** zbuduj aplikację w Xcode ([ios/PhoneBox](../ios/PhoneBox/README.md)). W ustawieniach aplikacji na Macu włącz **Consenti il collegamento via Wi-Fi**, wybierz **Associa un dispositivo…** i zeskanuj kod.
- **Android:** zainstaluj adb, włącz debugowanie USB i podłącz kabel. Aby mieć nowe funkcje, zbuduj aplikację z tych źródeł.

Z bezpłatnym kontem dewelopera Apple aplikację na iOS trzeba instalować ponownie co 7 dni.

Aplikacja na Maca nie ma jeszcze Dockera, OBS, Home Assistant, Discorda i innych integracji oryginalnego agenta.

## Oryginalny agent (Windows, Linux, macOS)

Dalej opisany jest oryginalny projekt. Jego polecenia instalują jego wydania, bez funkcji wymienionych wyżej.

<p align="center"><img src="hero-0.6.png" width="900" alt="PhoneBox na trzech telefonach"><br>
<sub>Przykładowe układy z danymi demonstracyjnymi.</sub></p>

PhoneBox łączy pełnoekranową **aplikację Android** z lekkim **agentem na komputer**. Zaprojektuj panel w edytorze wizualnym w przeglądarce: **123 widżetów**, **30 szablonów**, wiele stron i podgląd na żywo.

## Możliwości

| Zastosowanie | Co wyświetla telefon |
|---|---|
| **Monitoring PC** | CPU, GPU, RAM, dyski, sieć i ping; wykresy, szczegóły GPU i zarządzanie procesami |
| **Kodowanie AI** | Limity Claude, Codex i Antigravity; lokalne sesje Claude Code i Codex; przeglądy GitHub i status CI |
| **Sterowanie dotykowe** | Skróty aplikacji i URL, makra; dźwięk, mikrofon, multimedia, OBS i system przez [Control Deck](CONTROL-DECK.md) |
| **Na co dzień** | Odtwarzacz, radio internetowe, zegary, pogoda, kalendarze, notatki, listy, pomodoro i minutniki |
| **Automatyzacja** | Webhooki, powiadomienia, Home Assistant i reguły reaktywne |

## Szybki start

### 1. Zainstaluj agenta na komputerze

**Windows 10/11 x64** (PowerShell):

```powershell
irm https://raw.githubusercontent.com/ersinkoc/phonebox/main/setup.ps1 | iex
```

**Linux lub macOS**:

```sh
curl -fsSL https://raw.githubusercontent.com/ersinkoc/phonebox/main/setup.sh | bash
```

Ustawienia otworzą się pod adresem <http://127.0.0.1:8765>. Zobacz [przewodnik instalacji](SETUP.md).

### 2. Połącz telefon

| USB | Tylko Wi-Fi |
|---|---|
| Włącz **Opcje programistyczne → Debugowanie USB** i podłącz kabel. | Zainstaluj APK z [najnowszego wydania](https://github.com/ersinkoc/phonebox/releases/latest), włącz **Wi-Fi & Tailscale** i zeskanuj kod QR. |

### 3. Dostosuj

Otwórz <http://127.0.0.1:8765>, wybierz szablon w sekcji **Strony**, ułóż widżety na siatce 12×6 i kliknij **Zapisz**.

## Dokumentacja

| Przewodnik | Zawartość |
|---|---|
| [Instalacja i połączenia](SETUP.md) | Opcje, USB, Wi-Fi, Tailscale, aktualizacje i rozwiązywanie problemów |
| [Podręcznik użytkownika](GUIDE.md) | Szablony, widżety, integracje AI, edytor, webhooki i reguły |
| [Wygląd](APPEARANCE.md) | Czcionki, powierzchnie, presety i podgląd |
| [Control Deck](CONTROL-DECK.md) | Dźwięk, multimedia, OBS, skróty i zadania |
| [Rozwój](DEVELOPMENT.md) | Architektura, lokalne demo, budowanie i testy |
| [Prywatność](../PRIVACY.md) | Połączenia wychodzące i bezpieczeństwo |

## Licencja

[MIT](../LICENSE)
