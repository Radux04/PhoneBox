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
  <b>한국어</b> ·
  <a href="README.id.md">Bahasa Indonesia</a> ·
  <a href="README.th.md">ไทย</a> ·
  <a href="README.uk.md">Українська</a> ·
  <a href="README.hi.md">हिन्दी</a> ·
  <a href="README.cs.md">Čeština</a> ·
  <a href="README.ar.md">العربية</a> ·
  <a href="README.zh-Hant.md">中文（繁體）</a>
</p>

<p align="center"><b>iPad, iPhone 또는 오래된 Android 휴대폰을 Mac용 데스크 패널로 바꿔 보세요.</b><br>
Wi-Fi 또는 USB로 Mac 상태, Claude Code 세션과 할당량, 음악을 보고 터치로 제어합니다.</p>

<p align="center"><a href="https://github.com/Radux04/PhoneBox/releases"><b>Mac용 다운로드</b></a></p>

<p align="center">
  <a href="https://github.com/Radux04/PhoneBox/actions/workflows/build.yml"><img src="https://github.com/Radux04/PhoneBox/actions/workflows/build.yml/badge.svg" alt="build"></a>
  <img src="https://img.shields.io/badge/macOS-15%2B-000000" alt="macOS 15+">
  <img src="https://img.shields.io/badge/iOS%20%C2%B7%20iPadOS-15%2B-000000" alt="iOS / iPadOS 15+">
  <img src="https://img.shields.io/badge/Android-5%2B-3ddc84" alt="Android 5+">
  <a href="../LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue" alt="MIT"></a>
</p>

<p align="center"><img src="screenshots/ipad.jpg" width="900" alt="iPad의 패널. Mac 이름은 흐리게 처리했습니다."><br>
<sub>iPad의 패널. Mac 이름은 흐리게 처리했습니다.</sub></p>

이 저장소는 [ersinkoc/phonebox](https://github.com/ersinkoc/phonebox)를 기반으로 합니다. 네이티브 Mac 앱, iPad 레이아웃, 패널의 macOS 모양을 추가합니다.

## 새로운 기능

- **네이티브 Mac 앱**: Swift로 만든 메뉴 막대 앱입니다. 실시간 미리보기가 있는 페이지 편집기, 휴대폰(12 × 6)과 iPad(12 × 10)용 별도 페이지, 서명된 업데이트를 제공합니다. 화면은 이탈리아어입니다.
- **macOS 테마:** 검은 배경과 Liquid Glass 스타일 타일. Mac이 연결된 동안에만 표시됩니다.
- **Dock:** Mac에서 열려 있는 앱을 보여 줍니다. 점은 맨 앞 앱을 나타내고, 탭하면 앱이 앞으로 나옵니다.
- **음악과 Spotify**: 앨범 표지와 음량을 지원합니다. iPad와 iPhone에서는 Apple Music과 비슷한 제어, 세로 음량, 크기 조절을 제공합니다.
- **Claude Code:** 할당량, 실행 중인 세션, 패널에서 답할 수 있는 권한 요청.
- **Mac 화면 따라가기:** 패널이 화면과 함께 꺼지고 다시 켜집니다(처음에는 꺼짐).

## Mac에 설치

1. **macOS 15 이상**이 필요합니다. [GitHub Releases](https://github.com/Radux04/PhoneBox/releases)에서 zip을 받아 SHA-256을 확인하세요.
2. 압축을 풀고 **PhoneBox Native.app**을 응용 프로그램으로 옮겨 여세요.
3. 이 앱은 **공증되지 않았습니다**. **시스템 설정 › 개인정보 보호 및 보안 › 그래도 열기**에서 허용하세요. Intel 버전은 실행된 적이 없습니다.

- **iPad 또는 iPhone:** Xcode로 앱을 빌드하세요([ios/PhoneBox](../ios/PhoneBox/README.md)). Mac 앱 설정에서 **Consenti il collegamento via Wi-Fi**를 켜고 **Associa un dispositivo**…를 선택해 코드를 스캔하세요.
- **Android:** adb를 설치하고 USB 디버깅을 켠 뒤 케이블을 연결하세요. 새 기능을 쓰려면 이 소스에서 앱을 빌드하세요.

무료 Apple 개발자 계정에서는 iOS 앱을 7일마다 다시 설치해야 합니다.

Mac 앱에는 아직 Docker, OBS, Home Assistant, Discord 등 원래 에이전트의 통합 기능이 없습니다.

## 원래 에이전트(Windows, Linux, macOS)

여기부터는 원래 프로젝트에 대한 설명입니다. 해당 명령은 위 기능이 없는 원래 프로젝트의 버전을 설치합니다.

<p align="center"><img src="hero-0.6.png" width="900" alt="PhoneBox 3개의 Android 전화기에서 자동화, 홈 및 플래너 페이지를 보여주는 모습"></p>

## 할 수 있는 일

- CPU, GPU, 메모리, 디스크, 네트워크 및 실행 중인 프로세스를 모니터링합니다.
- Claude 및 Codex 세션, AI 사용 한도, GitHub 리뷰, CI 상태를 확인합니다.
- Control Deck에서 바로가기와 매크로를 실행하고 오디오와 OBS를 제어합니다.
- 시계, 날씨, 일정, 노트, 미디어 및 Home Assistant 컨트롤을 보여줍니다.
- 시각적 편집기에서 페이지와 위젯을 배치하고 저장하기 전에 미리 봅니다.

<p align="center"><a href="tour-0.6.mp4"><img src="tour-0.6.gif" width="780" alt="알림, 권한 프롬프트 및 자동 페이지 전환을 보여주는 PhoneBox 투어"></a><br>
<sub>데모 데이터: 알림, 권한 프롬프트 및 자동 페이지 전환. <a href="tour-0.6.mp4">MP4를 보세요</a></sub></p>

## 빠른 시작

Android 5.0 이상의 전화(Android 6 이상이 권장됨)와 지원되는 컴퓨터를 사용합니다. 에이전트에는 .NET 런타임이 포함됩니다.

### 1. 데스크톱 에이전트 설치

Windows 10/11 x64에서는 PowerShell에서 다음 명령을 실행합니다.

```powershell
irm https://raw.githubusercontent.com/ersinkoc/phonebox/main/setup.ps1 | iex
```

Linux 또는 macOS에서는 일반 사용자 계정에서 다음 명령을 실행합니다.

```sh
curl -fsSL https://raw.githubusercontent.com/ersinkoc/phonebox/main/setup.sh | bash
```

설치 스크립트는 릴리스 체크섬을 확인하고 설정 페이지를 엽니다. USB로 휴대전화 앱을 설치할 수도 있습니다. 설정과 페어링을 유지하면서 업데이트하거나 복구하려면 스크립트를 다시 실행하세요.

### 2. 휴대폰 연결

Windows 트레이에서 설정 페이지를 열거나 아래 주소를 방문하십시오. <http://127.0.0.1:8765>

- USB로 연결하려면 휴대전화에서 USB 디버깅을 켜고 데이터 케이블을 연결한 뒤 컴퓨터 연결을 허용하세요. 설치 스크립트나 설정 편집기의 휴대전화 앱 설치 버튼으로 앱을 설치할 수 있습니다.
- Wi-Fi로 연결하려면 최신 릴리스의 APK를 설치하세요. 에이전트 설정에서 Wi-Fi를 켜고 저장한 뒤 다시 시작합니다. Wi-Fi 페어링 메뉴에서 QR 코드를 스캔하고 두 기기의 확인 코드가 같은지 확인하세요.

## 개인정보 보호 및 보안

PhoneBox는 휴대전화와 컴퓨터를 직접 연결합니다. 계정이 필요 없고 원격 측정 데이터를 보내지 않습니다. 일부 선택 위젯은 사용자가 설정한 서비스에 연결합니다.

## 문서화

- [설치, 서명 및 문제 해결](SETUP.md)
- [사용자 가이드 및 위젯 갤러리](GUIDE.md)
- [테마, 서체 및 미리보기](APPEARANCE.md)
- [Control Deck 가이드](CONTROL-DECK.md)
- [개발 및 테스트](DEVELOPMENT.md)
- [개인정보 보호 정책](../PRIVACY.md)
- [변경 사항](../CHANGELOG.md)

## 라이선스

[PhoneBox MIT 라이선스로 배포됩니다.](../LICENSE)
