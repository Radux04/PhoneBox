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
  <b>Bahasa Indonesia</b> ·
  <a href="README.th.md">ไทย</a> ·
  <a href="README.uk.md">Українська</a> ·
  <a href="README.hi.md">हिन्दी</a> ·
  <a href="README.cs.md">Čeština</a> ·
  <a href="README.ar.md">العربية</a> ·
  <a href="README.zh-Hant.md">中文（繁體）</a>
</p>

<p align="center"><b>Ubah iPad, iPhone, atau ponsel Android lama menjadi panel meja untuk Mac Anda.</b><br>
Statistik Mac, sesi dan kuota Claude Code, musik, dan kontrol sentuh lewat Wi-Fi atau USB.</p>

<p align="center"><a href="https://github.com/Radux04/PhoneBox/releases"><b>Unduh untuk Mac</b></a></p>

<p align="center">
  <a href="https://github.com/Radux04/PhoneBox/actions/workflows/build.yml"><img src="https://github.com/Radux04/PhoneBox/actions/workflows/build.yml/badge.svg" alt="build"></a>
  <img src="https://img.shields.io/badge/macOS-15%2B-000000" alt="macOS 15+">
  <img src="https://img.shields.io/badge/iOS%20%C2%B7%20iPadOS-15%2B-000000" alt="iOS / iPadOS 15+">
  <img src="https://img.shields.io/badge/Android-5%2B-3ddc84" alt="Android 5+">
  <a href="../LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue" alt="MIT"></a>
</p>

<p align="center"><img src="screenshots/ipad.jpg" width="900" alt="Panel di iPad. Nama Mac diburamkan."><br>
<sub>Panel di iPad. Nama Mac diburamkan.</sub></p>

Repositori ini didasarkan pada [ersinkoc/phonebox](https://github.com/ersinkoc/phonebox). Ditambahkan aplikasi Mac native, tata letak iPad, dan tampilan macOS untuk panel.

## Yang baru

- **Aplikasi Mac native** di bilah menu, dalam Swift: editor halaman dengan pratinjau langsung, halaman terpisah untuk ponsel (12 × 6) dan iPad (12 × 10), pembaruan bertanda tangan. Antarmukanya berbahasa Italia.
- **Tema macOS:** latar hitam dan ubin bergaya Liquid Glass, hanya selama Mac terhubung.
- **Dock:** aplikasi yang terbuka di Mac; titik menandai yang di depan dan satu ketukan membawa aplikasi ke depan.
- **Musik dan Spotify** dengan sampul dan volume. Di iPad dan iPhone kontrolnya mirip Apple Music, dengan volume vertikal dan ukuran yang bisa diatur.
- **Claude Code:** kuota, sesi yang berjalan, dan permintaan izin yang dijawab dari panel.
- **Mengikuti layar Mac:** panel padam dan menyala bersamanya (awalnya nonaktif).

## Pemasangan di Mac

1. Diperlukan **macOS 15 atau lebih baru**. Unduh zip dari [GitHub Releases](https://github.com/Radux04/PhoneBox/releases) dan periksa SHA-256-nya.
2. Ekstrak, pindahkan **PhoneBox Native.app** ke Aplikasi, lalu buka.
3. Aplikasi ini **belum dinotarisasi**: izinkan di **Pengaturan Sistem › Privasi & Keamanan › Tetap Buka**. Versi Intel belum pernah dijalankan.

- **iPad atau iPhone:** bangun aplikasi dengan Xcode ([ios/PhoneBox](../ios/PhoneBox/README.md)). Di pengaturan aplikasi Mac aktifkan **Consenti il collegamento via Wi-Fi**, pilih **Associa un dispositivo…**, lalu pindai kodenya.
- **Android:** pasang adb, aktifkan debugging USB, dan sambungkan kabel. Untuk fitur baru, bangun aplikasi dari sumber ini.

Dengan akun pengembang Apple gratis, aplikasi iOS harus dipasang ulang setiap 7 hari.

Aplikasi Mac belum memiliki Docker, OBS, Home Assistant, Discord, dan integrasi lain dari agen asli.

## Agen asli (Windows, Linux, macOS)

Mulai dari sini dijelaskan proyek asli. Perintahnya memasang rilis proyek itu, tanpa fitur di atas.

<p align="center"><img src="hero-0.6.png" width="900" alt="PhoneBox menunjukkan otomatisasi, rumah dan halaman perencana pada tiga telepon Android"></p>

## Yang dapat Anda lakukan

- Pantau CPU, GPU, RAM, penyimpanan, jaringan, dan proses yang berjalan.
- Lihat sesi Claude dan Codex, kuota AI, peninjauan GitHub, dan status CI.
- Jalankan pintasan dan makro, atur audio, serta kendalikan OBS melalui Control Deck.
- Tampilkan jam, cuaca, kalender, catatan, media, dan kontrol Home Assistant.
- Susun halaman dan widget di editor visual. Lihat pratinjaunya sebelum menyimpan.

<p align="center"><a href="tour-0.6.mp4"><img src="tour-0.6.gif" width="780" alt="PhoneBox tur menunjukkan notifikasi, peringatan izin dan penggantian halaman otomatis"></a><br>
<sub>Data demo: pemberitahuan, prompt izin dan penggantian halaman otomatis. <a href="tour-0.6.mp4">Lihat MP4</a></sub></p>

## Mulai cepat

Gunakan telepon Android 5.0 atau lebih baru (Android 6 atau lebih baru direkomendasikan) dan komputer yang didukung. Agen ini termasuk runtime .NET.

### 1. Pasang agen desktop

Di Windows 10/11 x64, jalankan perintah berikut di PowerShell.

```powershell
irm https://raw.githubusercontent.com/ersinkoc/phonebox/main/setup.ps1 | iex
```

Di Linux atau macOS, jalankan perintah berikut sebagai pengguna biasa.

```sh
curl -fsSL https://raw.githubusercontent.com/ersinkoc/phonebox/main/setup.sh | bash
```

Skrip pemasangan memeriksa checksum rilis dan membuka halaman pengaturan. Skrip juga dapat memasang aplikasi ponsel melalui USB. Jalankan lagi untuk memperbarui atau memperbaiki pemasangan sambil mempertahankan pengaturan dan perangkat yang tersanding.

### 2. Sambungkan telepon

Buka halaman pengaturan dari tray Windows atau kunjungi alamat di bawah ini. <http://127.0.0.1:8765>

- USB. Aktifkan proses debug USB di ponsel, sambungkan kabel data, lalu izinkan koneksi komputer. Pasang aplikasi melalui skrip pemasangan atau tombol pemasangan aplikasi ponsel di editor pengaturan.
- Wi-Fi. Pasang APK dari rilis terbaru. Aktifkan Wi-Fi di pengaturan agen, simpan, lalu mulai ulang. Pilih opsi penyandingan ponsel melalui Wi-Fi, pindai kode QR, dan pastikan kode verifikasi pada kedua perangkat sama.

## Privasi dan keamanan

PhoneBox menghubungkan ponsel dan komputer secara langsung. Anda tidak memerlukan akun PhoneBox dan aplikasi tidak mengirim telemetri. Sebagian widget opsional menghubungi layanan yang Anda atur.

## Dokumentasi

- [Pemasangan, tanda tangan dan penyelesaian masalah](SETUP.md)
- [Panduan pengguna dan galeri widget](GUIDE.md)
- [Tema, fonta dan pratinjau](APPEARANCE.md)
- [panduan Control Deck](CONTROL-DECK.md)
- [Pengembangan dan uji coba](DEVELOPMENT.md)
- [Kebijakan Privasi](../PRIVACY.md)
- [Changelog](../CHANGELOG.md)

## Lisensi

[PhoneBox dirilis di bawah MIT License.](../LICENSE)
