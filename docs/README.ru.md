<p align="center"><img src="../agent/PhoneBox.Agent/phonebox.ico" width="72" alt="Значок PhoneBox"></p>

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
  <b>Русский</b> ·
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

<p align="center"><b>Превратите iPad, iPhone или старый телефон Android в настольную панель для вашего Mac.</b><br>
Статистика Mac, сеансы и квоты Claude Code, музыка и сенсорное управление по Wi-Fi или USB.</p>

<p align="center"><a href="https://github.com/Radux04/PhoneBox/releases"><b>Скачать для Mac</b></a></p>

<p align="center">
  <a href="https://github.com/Radux04/PhoneBox/actions/workflows/build.yml"><img src="https://github.com/Radux04/PhoneBox/actions/workflows/build.yml/badge.svg" alt="build"></a>
  <img src="https://img.shields.io/badge/macOS-15%2B-000000" alt="macOS 15+">
  <img src="https://img.shields.io/badge/iOS%20%C2%B7%20iPadOS-15%2B-000000" alt="iOS / iPadOS 15+">
  <img src="https://img.shields.io/badge/Android-5%2B-3ddc84" alt="Android 5+">
  <a href="../LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue" alt="MIT"></a>
</p>

<p align="center"><img src="screenshots/ipad.jpg" width="900" alt="Панель на iPad. Имя Mac размыто."><br>
<sub>Панель на iPad. Имя Mac размыто.</sub></p>

Этот репозиторий основан на [ersinkoc/phonebox](https://github.com/ersinkoc/phonebox). Он добавляет нативное приложение для Mac, макет для iPad и оформление панели в стиле macOS.

## Что нового

- **Нативное приложение для Mac** в строке меню, на Swift: редактор страниц с живым предпросмотром, отдельные страницы для телефона (12 × 6) и iPad (12 × 10), подписанные обновления. Интерфейс на итальянском языке.
- **Тема macOS:** чёрный фон и плитки в стиле Liquid Glass, только пока подключён Mac.
- **Dock:** открытые на Mac приложения; точка отмечает активное, касание выводит приложение на передний план.
- **Музыка и Spotify** с обложками и громкостью. На iPad и iPhone управление похоже на Apple Music: вертикальная громкость и настраиваемый размер.
- **Claude Code:** квоты, текущие сеансы и запросы разрешений, на которые можно ответить с панели.
- **Следует за экраном Mac:** панель гаснет и включается вместе с ним (изначально выключено).

## Установка на Mac

1. Нужна **macOS 15 или новее**. Скачайте zip со страницы [GitHub Releases](https://github.com/Radux04/PhoneBox/releases) и проверьте SHA-256.
2. Распакуйте его, переместите **PhoneBox Native.app** в «Программы» и откройте.
3. Приложение **не нотариально заверено Apple**: разрешите его в **Системные настройки › Конфиденциальность и безопасность › Всё равно открыть**. Версия для Intel ни разу не запускалась.

- **iPad или iPhone:** соберите приложение в Xcode ([ios/PhoneBox](../ios/PhoneBox/README.md)). В настройках приложения для Mac включите **Consenti il collegamento via Wi-Fi**, выберите **Associa un dispositivo…** и отсканируйте код.
- **Android:** установите adb, включите отладку по USB и подключите кабель. Для новых функций соберите приложение из этих исходников.

С бесплатной учётной записью разработчика Apple приложение iOS нужно переустанавливать каждые 7 дней.

В приложении для Mac пока нет Docker, OBS, Home Assistant, Discord и других интеграций исходного агента.

## Исходный агент (Windows, Linux, macOS)

Далее описан исходный проект. Его команды устанавливают его выпуски, без перечисленных выше функций.

<p align="center"><img src="hero-0.6.png" width="900" alt="PhoneBox на трёх телефонах"><br>
<sub>Примеры макетов с демо-данными.</sub></p>

PhoneBox объединяет полноэкранное **Android-приложение** с компактным **десктопным агентом**. Настройте панель в визуальном редакторе в браузере: **123 виджетов**, **30 шаблонов**, несколько страниц и предпросмотр в реальном времени.

## Возможности

| Назначение | Что отображается на телефоне |
|---|---|
| **Мониторинг ПК** | CPU, GPU, RAM, диски, сеть и пинг; графики, детали GPU и управление процессами |
| **ИИ-кодинг** | Квоты Claude, Codex и Antigravity; локальные сессии Claude Code и Codex; ревью GitHub и статус CI |
| **Сенсорное управление** | Ярлыки приложений и URL, макросы; звук, микрофон, медиа, OBS и система через [Control Deck](CONTROL-DECK.md) |
| **На каждый день** | Сейчас играет, интернет-радио, часы, погода, календари, заметки, списки, помодоро и таймеры |
| **Автоматизация** | Вебхуки, уведомления, Home Assistant и реактивные правила |

## Быстрый старт

### 1. Установите десктопный агент

**Windows 10/11 x64** (PowerShell):

```powershell
irm https://raw.githubusercontent.com/ersinkoc/phonebox/main/setup.ps1 | iex
```

**Linux или macOS**:

```sh
curl -fsSL https://raw.githubusercontent.com/ersinkoc/phonebox/main/setup.sh | bash
```

Настройки откроются по адресу <http://127.0.0.1:8765>. Подробнее в [руководстве по установке](SETUP.md).

### 2. Подключите телефон

| USB | Только Wi-Fi |
|---|---|
| Включите **Для разработчиков → Отладка по USB** и подключите кабель. | Установите APK из [последнего релиза](https://github.com/ersinkoc/phonebox/releases/latest), включите **Wi-Fi & Tailscale** и отсканируйте QR-код. |

### 3. Настройте под себя

Откройте <http://127.0.0.1:8765>, выберите шаблон во вкладке **Страницы**, разместите виджеты на сетке 12×6 и нажмите **Сохранить**.

## Документация

| Руководство | Содержание |
|---|---|
| [Установка и подключения](SETUP.md) | Параметры, USB, Wi-Fi, Tailscale, обновления и устранение неполадок |
| [Руководство пользователя](GUIDE.md) | Шаблоны, виджеты, ИИ-интеграции, редактор, вебхуки и правила |
| [Внешний вид](APPEARANCE.md) | Шрифты, поверхности, пресеты и предпросмотр |
| [Control Deck](CONTROL-DECK.md) | Звук, медиа, OBS, ярлыки и задачи |
| [Разработка](DEVELOPMENT.md) | Архитектура, локальное демо, сборка и тесты |
| [Конфиденциальность](../PRIVACY.md) | Исходящие соединения и безопасность |

## Лицензия

[MIT](../LICENSE)
