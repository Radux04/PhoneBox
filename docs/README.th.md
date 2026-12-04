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
  <b>ไทย</b> ·
  <a href="README.uk.md">Українська</a> ·
  <a href="README.hi.md">हिन्दी</a> ·
  <a href="README.cs.md">Čeština</a> ·
  <a href="README.ar.md">العربية</a> ·
  <a href="README.zh-Hant.md">中文（繁體）</a>
</p>

<p align="center"><b>เปลี่ยน iPad, iPhone หรือโทรศัพท์ Android เครื่องเก่าให้เป็นแผงตั้งโต๊ะสำหรับ Mac ของคุณ</b><br>
ดูสถานะ Mac เซสชันและโควตา Claude Code เพลง และควบคุมด้วยการแตะผ่าน Wi-Fi หรือ USB</p>

<p align="center"><a href="https://github.com/Radux04/PhoneBox/releases"><b>ดาวน์โหลดสำหรับ Mac</b></a></p>

<p align="center">
  <a href="https://github.com/Radux04/PhoneBox/actions/workflows/build.yml"><img src="https://github.com/Radux04/PhoneBox/actions/workflows/build.yml/badge.svg" alt="build"></a>
  <img src="https://img.shields.io/badge/macOS-15%2B-000000" alt="macOS 15+">
  <img src="https://img.shields.io/badge/iOS%20%C2%B7%20iPadOS-15%2B-000000" alt="iOS / iPadOS 15+">
  <img src="https://img.shields.io/badge/Android-5%2B-3ddc84" alt="Android 5+">
  <a href="../LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue" alt="MIT"></a>
</p>

<p align="center"><img src="screenshots/ipad.jpg" width="900" alt="แผงบน iPad ชื่อ Mac ถูกทำให้เบลอ"><br>
<sub>แผงบน iPad ชื่อ Mac ถูกทำให้เบลอ</sub></p>

คลังนี้พัฒนาต่อจาก [ersinkoc/phonebox](https://github.com/ersinkoc/phonebox) โดยเพิ่มแอป Mac แบบเนทีฟ เลย์เอาต์สำหรับ iPad และรูปลักษณ์ macOS ให้แผง

## มีอะไรใหม่

- **แอป Mac แบบเนทีฟ** บนแถบเมนู เขียนด้วย Swift มีตัวแก้ไขหน้าพร้อมตัวอย่างสด หน้าแยกสำหรับโทรศัพท์ (12 × 6) และ iPad (12 × 10) และการอัปเดตที่ลงลายเซ็น ส่วนติดต่อเป็นภาษาอิตาลี
- **ธีม macOS:** พื้นหลังสีดำและไทล์สไตล์ Liquid Glass แสดงเฉพาะเมื่อเชื่อมต่อกับ Mac
- **Dock:** แอปที่เปิดอยู่บน Mac จุดบอกแอปที่อยู่ด้านหน้า แตะเพื่อนำแอปมาด้านหน้า
- **เพลงและ Spotify** พร้อมภาพปกและระดับเสียง บน iPad และ iPhone ปุ่มควบคุมคล้าย Apple Music มีแถบเสียงแนวตั้งและปรับขนาดได้
- **Claude Code:** โควตา เซสชันที่กำลังทำงาน และคำขอสิทธิ์ที่ตอบได้จากแผง
- **ตามหน้าจอ Mac:** แผงดับและสว่างตามหน้าจอ (เริ่มต้นปิดอยู่)

## การติดตั้งบน Mac

1. ต้องใช้ **macOS 15 ขึ้นไป** ดาวน์โหลดไฟล์ zip จาก [GitHub Releases](https://github.com/Radux04/PhoneBox/releases) แล้วตรวจสอบ SHA-256
2. แตกไฟล์ ย้าย **PhoneBox Native.app** ไปที่โฟลเดอร์แอปพลิเคชัน แล้วเปิด
3. แอปนี้ **ยังไม่ผ่านการรับรองจาก Apple (notarized)** ให้อนุญาตที่ **การตั้งค่าระบบ › ความเป็นส่วนตัวและความปลอดภัย › เปิดต่อไป** รุ่น Intel ยังไม่เคยถูกเรียกใช้

- **iPad หรือ iPhone:** สร้างแอปด้วย Xcode ([ios/PhoneBox](../ios/PhoneBox/README.md)) ในการตั้งค่าของแอป Mac เปิด **Consenti il collegamento via Wi-Fi** เลือก **Associa un dispositivo…** แล้วสแกนรหัส
- **Android:** ติดตั้ง adb เปิดการแก้ไขข้อบกพร่อง USB แล้วต่อสาย หากต้องการคุณสมบัติใหม่ ให้สร้างแอปจากซอร์สนี้

หากใช้บัญชีนักพัฒนา Apple แบบฟรี ต้องติดตั้งแอป iOS ใหม่ทุก 7 วัน

แอป Mac ยังไม่มี Docker, OBS, Home Assistant, Discord และการเชื่อมต่ออื่น ๆ ของเอเจนต์ต้นฉบับ

## เอเจนต์ต้นฉบับ (Windows, Linux, macOS)

ต่อจากนี้เป็นคำอธิบายโครงการต้นฉบับ คำสั่งจะติดตั้งรุ่นของโครงการนั้นซึ่งไม่มีคุณสมบัติข้างต้น

<p align="center"><img src="hero-0.6.png" width="900" alt="PhoneBox แสดงหน้าอัตโนมัติ, หน้าบ้าน และหน้าวางแผนบนสาม Android โทรศัพท์"></p>

## สิ่งที่ทำได้

- ติดตาม CPU, GPU, RAM, ดิสก์, เครือข่าย และโปรเซสที่กำลังทำงาน
- ดูเซสชัน Claude และ Codex โควตาการใช้ AI การตรวจโค้ดบน GitHub และสถานะ CI
- ใช้ทางลัดและมาโคร ปรับเสียง และควบคุม OBS ผ่าน Control Deck
- แสดงนาฬิกา อากาศ ปฏิทิน โน๊ต สื่อมวลชน และตัวควบคุม Home Assistant
- จัดหน้าและวิดเจ็ตในตัวแก้ไขแบบภาพ แล้วดูตัวอย่างก่อนบันทึก

<p align="center"><a href="tour-0.6.mp4"><img src="tour-0.6.gif" width="780" alt="PhoneBox การแสดงการแจ้งเตือน, คำถามขออนุญาต และเปลี่ยนหน้าอัตโนมัติ"></a><br>
<sub>ข้อมูลการทดลอง: การแจ้งเตือน, คำถามขออนุญาต และเปลี่ยนหน้าอัตโนมัติ <a href="tour-0.6.mp4">ดู MP4</a></sub></p>

## เริ่มเร็ว

ใช้โทรศัพท์ Android 5.0 หรือรุ่นใหม่กว่า (แนะนำให้ใช้ Android 6) และคอมพิวเตอร์ที่รองรับ

### 1. ติดตั้งตัวแทนพื้นที่ทำงาน

สำหรับ Windows 10/11 x64 ให้รันคำสั่งต่อไปนี้ใน PowerShell

```powershell
irm https://raw.githubusercontent.com/ersinkoc/phonebox/main/setup.ps1 | iex
```

สำหรับ Linux หรือ macOS ให้รันคำสั่งต่อไปนี้ด้วยบัญชีผู้ใช้ปกติ

```sh
curl -fsSL https://raw.githubusercontent.com/ersinkoc/phonebox/main/setup.sh | bash
```

สคริปต์ติดตั้งตรวจสอบเช็กซัมของรุ่นที่ดาวน์โหลดแล้วเปิดหน้าการตั้งค่า คุณยังติดตั้งแอปบนโทรศัพท์ผ่าน USB ได้ด้วย รันสคริปต์ซ้ำเพื่ออัปเดตหรือซ่อมแซมโดยเก็บการตั้งค่าและการจับคู่ไว้

### 2. เชื่อมโทรศัพท์

เปิดหน้าปรับแต่งจากถาด Windows หรือไปที่ที่อยู่ด้านล่างนี้ <http://127.0.0.1:8765>

- USB เปิดการแก้ไขข้อบกพร่อง USB บนโทรศัพท์ ต่อสายข้อมูล และอนุญาตให้คอมพิวเตอร์เชื่อมต่อ ใช้สคริปต์ติดตั้งหรือปุ่มติดตั้งแอปบนโทรศัพท์ในหน้าการตั้งค่า
- Wi-Fi ติดตั้ง APK จากรุ่นล่าสุด เปิด Wi-Fi ในการตั้งค่าของเอเจนต์ บันทึก แล้วเริ่มเอเจนต์ใหม่ เลือกจับคู่โทรศัพท์ผ่าน Wi-Fi สแกนรหัส QR และตรวจสอบว่ารหัสยืนยันบนอุปกรณ์ทั้งสองตรงกัน

## ความเป็นส่วนตัวและความปลอดภัย

PhoneBox เชื่อมโทรศัพท์กับคอมพิวเตอร์โดยตรง ไม่ต้องมีบัญชีและไม่ส่งข้อมูลการใช้งาน วิดเจ็ตเสริมบางตัวติดต่อเฉพาะบริการที่คุณตั้งค่าไว้

## เอกสาร

- [การติดตั้ง เซ็นชื่อ และแก้ไขปัญหา](SETUP.md)
- [คำแนะนำผู้ใช้และภาพวิดเจ็ต](GUIDE.md)
- [ชุดตกแต่ง, แบบอักษร และตัวอย่าง](APPEARANCE.md)
- [คำแนะนำ Control Deck](CONTROL-DECK.md)
- [การพัฒนาและทดสอบ](DEVELOPMENT.md)
- [นโยบายความเป็นส่วนตัว](../PRIVACY.md)
- [รายการเปลี่ยนแปลง](../CHANGELOG.md)

## ใบอนุญาต

[PhoneBox ถูกปล่อยออกมาภายใต้ MIT License](../LICENSE)
