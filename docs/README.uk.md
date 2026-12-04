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
  <b>Українська</b> ·
  <a href="README.hi.md">हिन्दी</a> ·
  <a href="README.cs.md">Čeština</a> ·
  <a href="README.ar.md">العربية</a> ·
  <a href="README.zh-Hant.md">中文（繁體）</a>
</p>

<p align="center"><b>Перетворіть iPad, iPhone або старий телефон Android на настільну панель для вашого Mac.</b><br>
Статистика Mac, сеанси та квоти Claude Code, музика й сенсорне керування через Wi-Fi або USB.</p>

<p align="center"><a href="https://github.com/Radux04/PhoneBox/releases"><b>Завантажити для Mac</b></a></p>

<p align="center">
  <a href="https://github.com/Radux04/PhoneBox/actions/workflows/build.yml"><img src="https://github.com/Radux04/PhoneBox/actions/workflows/build.yml/badge.svg" alt="build"></a>
  <img src="https://img.shields.io/badge/macOS-15%2B-000000" alt="macOS 15+">
  <img src="https://img.shields.io/badge/iOS%20%C2%B7%20iPadOS-15%2B-000000" alt="iOS / iPadOS 15+">
  <img src="https://img.shields.io/badge/Android-5%2B-3ddc84" alt="Android 5+">
  <a href="../LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue" alt="MIT"></a>
</p>

<p align="center"><img src="screenshots/ipad.jpg" width="900" alt="Панель на iPad. Назву Mac розмито."><br>
<sub>Панель на iPad. Назву Mac розмито.</sub></p>

Цей репозиторій базується на [ersinkoc/phonebox](https://github.com/ersinkoc/phonebox). Він додає нативну програму для Mac, макет для iPad і вигляд панелі у стилі macOS.

## Що нового

- **Нативна програма для Mac** у рядку меню, на Swift: редактор сторінок із живим переглядом, окремі сторінки для телефона (12 × 6) та iPad (12 × 10), підписані оновлення. Інтерфейс італійською мовою.
- **Тема macOS:** чорне тло й плитки у стилі Liquid Glass, лише поки під'єднано Mac.
- **Dock:** відкриті на Mac програми; крапка позначає активну, дотик виводить програму наперед.
- **Музика та Spotify** з обкладинками й гучністю. На iPad та iPhone керування схоже на Apple Music: вертикальна гучність і змінний розмір.
- **Claude Code:** квоти, поточні сеанси та запити дозволів, на які можна відповісти з панелі.
- **Стежить за екраном Mac:** панель гасне й вмикається разом із ним (спочатку вимкнено).

## Встановлення на Mac

1. Потрібна **macOS 15 або новіша**. Завантажте zip зі сторінки [GitHub Releases](https://github.com/Radux04/PhoneBox/releases) і перевірте SHA-256.
2. Розпакуйте його, перемістіть **PhoneBox Native.app** у «Програми» та відкрийте.
3. Програма **не нотаризована**: дозвольте її в **Системні параметри › Приватність і безпека › Усе одно відкрити**. Версію для Intel жодного разу не запускали.

- **iPad або iPhone:** зберіть програму в Xcode ([ios/PhoneBox](../ios/PhoneBox/README.md)). У параметрах програми для Mac увімкніть **Consenti il collegamento via Wi-Fi**, виберіть **Associa un dispositivo…** і відскануйте код.
- **Android:** встановіть adb, увімкніть налагодження USB і під'єднайте кабель. Для нових функцій зберіть програму з цих джерел.

З безкоштовним обліковим записом розробника Apple програму iOS треба перевстановлювати кожні 7 днів.

Програма для Mac поки не має Docker, OBS, Home Assistant, Discord та інших інтеграцій початкового агента.

## Початковий агент (Windows, Linux, macOS)

Далі описано початковий проєкт. Його команди встановлюють його випуски, без наведених вище функцій.

<p align="center"><img src="hero-0.6.png" width="900" alt="PhoneBox показує автоматизацію, домашню сторінку та сторінки планувальника на трьох телефонах Android"></p>

## Що можна робити

- Стежити за процесором, графічним процесором, пам’яттю, дисками, мережею та запущеними процесами.
- Переглядати сеанси Claude та Codex, квоти ШІ, рецензії GitHub і стан CI.
- Запускати комбінації клавіш і макроси, налаштовувати звук та керувати OBS через Control Deck.
- Показувати годинники, погоду, календарі, нотатки, мультимедійні файли та елементи керування Home Assistant.
- Створювати сторінки й віджети у візуальному редакторі та переглядати зміни перед збереженням.

<p align="center"><a href="tour-0.6.mp4"><img src="tour-0.6.gif" width="780" alt="PhoneBox екскурсія, що показує сповіщення, запит на дозвіл і автоматичне перемикання сторінок"></a><br>
<sub>Демонстраційні дані: сповіщення, запит на дозвіл і автоматичне перемикання сторінок. <a href="tour-0.6.mp4">Переглянути MP4</a></sub></p>

## Швидкий запуск

Використовуйте телефон Android 5. 0 або пізнішої версії (рекомендується Android 6 або пізнішою) і комп’ ютер, який підтримує цю версію. Агент включає середовище виконання . NET.

### 1. Встановити агента стільниці

У Windows 10/11 x64 виконайте цю команду в PowerShell.

```powershell
irm https://raw.githubusercontent.com/ersinkoc/phonebox/main/setup.ps1 | iex
```

У Linux або macOS виконайте команду від імені свого користувача.

```sh
curl -fsSL https://raw.githubusercontent.com/ersinkoc/phonebox/main/setup.sh | bash
```

Сценарій встановлення перевіряє контрольну суму випуску та відкриває налаштування. Він також може встановити застосунок на телефон через USB. Запустіть його ще раз для оновлення або відновлення зі збереженням налаштувань і сполучень.

### 2. З' єднати телефон

Відкрийте сторінку параметрів з лотка Windows або відвідайте адресу, наведену нижче. <http://127.0.0.1:8765>

- USB. Увімкніть налагодження USB на телефоні, під’єднайте кабель з передаванням даних і дозвольте підключення комп’ютера. Встановіть застосунок через сценарій встановлення або кнопку в налаштуваннях.
- Wi-Fi. Встановіть APK з останнього випуску. Увімкніть Wi-Fi у налаштуваннях агента, збережіть зміни й перезапустіть агент. Виберіть створення пари через Wi-Fi, відскануйте QR-код і перевірте, чи збігається код підтвердження на обох пристроях.

## Конфіденційність і безпека

PhoneBox підключає телефон до комп’ютера напряму. Обліковий запис не потрібен, телеметрія не надсилається. Деякі необов’язкові віджети підключаються до налаштованих вами сервісів.

## Документація

- [Встановлення, підписування та виправлення помилок](SETUP.md)
- [Підручник користувача і галерея віджетів](GUIDE.md)
- [Теми, шрифти і перегляд](APPEARANCE.md)
- [Посібник по Control Deck](CONTROL-DECK.md)
- [Розробка і тестування](DEVELOPMENT.md)
- [Правила конфіденційності](../PRIVACY.md)
- [Журнал змін](../CHANGELOG.md)

## Ліцензія

[PhoneBox випущений під ліцензією MIT.](../LICENSE)
