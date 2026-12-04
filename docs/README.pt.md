<p align="center"><img src="../agent/PhoneBox.Agent/phonebox.ico" width="72" alt="Ícone do PhoneBox"></p>

<h1 align="center">PhoneBox</h1>

<p align="center">
  <a href="../README.md">English</a> ·
  <a href="README.tr.md">Türkçe</a> ·
  <a href="README.de.md">Deutsch</a> ·
  <a href="README.fr.md">Français</a> ·
  <a href="README.es.md">Español</a> ·
  <a href="README.it.md">Italiano</a> ·
  <b>Português</b> ·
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

<p align="center"><b>Transforme um iPad, um iPhone ou um Android antigo num painel de secretária para o seu Mac.</b><br>
Estatísticas do Mac, sessões e quotas do Claude Code, música e controlos táteis por Wi-Fi ou USB.</p>

<p align="center"><a href="https://github.com/Radux04/PhoneBox/releases"><b>Transferir para Mac</b></a></p>

<p align="center">
  <a href="https://github.com/Radux04/PhoneBox/actions/workflows/build.yml"><img src="https://github.com/Radux04/PhoneBox/actions/workflows/build.yml/badge.svg" alt="build"></a>
  <img src="https://img.shields.io/badge/macOS-15%2B-000000" alt="macOS 15+">
  <img src="https://img.shields.io/badge/iOS%20%C2%B7%20iPadOS-15%2B-000000" alt="iOS / iPadOS 15+">
  <img src="https://img.shields.io/badge/Android-5%2B-3ddc84" alt="Android 5+">
  <a href="../LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue" alt="MIT"></a>
</p>

<p align="center"><img src="screenshots/ipad.jpg" width="900" alt="O painel num iPad. O nome do Mac está desfocado."><br>
<sub>O painel num iPad. O nome do Mac está desfocado.</sub></p>

Este repositório baseia-se em [ersinkoc/phonebox](https://github.com/ersinkoc/phonebox). Acrescenta uma app nativa para Mac, um layout para iPad e um aspeto macOS para o painel.

## Novidades

- **App nativa para Mac** na barra de menus, em Swift: editor de páginas com pré-visualização em direto, páginas próprias para telemóvel (12 × 6) e iPad (12 × 10), atualizações assinadas. A interface está em italiano.
- **Tema macOS:** fundo preto e mosaicos ao estilo Liquid Glass, apenas enquanto um Mac está ligado.
- **Dock:** as apps abertas no Mac; um ponto assinala a que está à frente e um toque traz uma app para a frente.
- **Música e Spotify** com capas e volume. No iPad e no iPhone os controlos parecem-se com os do Apple Music, com volume vertical e tamanho ajustável.
- **Claude Code:** quotas, sessões em curso e pedidos de permissão a que se responde no painel.
- **Segue o ecrã do Mac:** o painel apaga-se e acende-se com ele (desativado de início).

## Instalação no Mac

1. Precisa do **macOS 15 ou posterior**. Transfira o zip das [GitHub Releases](https://github.com/Radux04/PhoneBox/releases) e verifique o SHA-256.
2. Descomprima-o, mova **PhoneBox Native.app** para Aplicações e abra-a.
3. A app **não está notarizada**: autorize-a em **Definições do Sistema › Privacidade e segurança › Abrir mesmo assim**. A versão Intel nunca foi executada.

- **iPad ou iPhone:** compile a app com o Xcode ([ios/PhoneBox](../ios/PhoneBox/README.md)). Nas definições da app do Mac ative **Consenti il collegamento via Wi-Fi**, escolha **Associa un dispositivo…** e leia o código.
- **Android:** instale o adb, ative a depuração USB e ligue o cabo. Para as novidades, compile a app a partir deste código.

Com uma conta de programador Apple gratuita, a app iOS tem de ser reinstalada a cada 7 dias.

A app do Mac ainda não tem Docker, OBS, Home Assistant, Discord nem outras integrações do agente original.

## Agente original (Windows, Linux, macOS)

A partir daqui descreve-se o projeto original. Os seus comandos instalam as versões dele, sem as funções acima.

<p align="center"><img src="hero-0.6.png" width="900" alt="PhoneBox em três telemóveis"><br>
<sub>Esquemas de exemplo com dados de demonstração.</sub></p>

O PhoneBox combina uma **aplicação Android** em ecrã inteiro com um pequeno **agente de ambiente de trabalho**. Crie o seu painel no editor visual no navegador: **124 widgets**, **30 modelos**, várias páginas e pré-visualização ao vivo.

## O que pode fazer

| Utilização | O que aparece no telemóvel |
|---|---|
| **Monitorização do PC** | CPU, GPU, RAM, discos, rede e ping; gráficos, detalhes da GPU e controlo de processos |
| **Programação com IA** | Quotas de Claude, Codex e Antigravity; sessões locais de Claude Code e Codex; revisões GitHub e estado CI |
| **Controlos táteis** | Atalhos de apps e URL, macros; áudio, microfone, multimédia, OBS e sistema via [Control Deck](CONTROL-DECK.md) |
| **Uso diário** | A reproduzir, rádio na internet, relógios, meteorologia, calendários, notas, listas, pomodoro e temporizadores |
| **Automação** | Webhooks, notificações, Home Assistant e regras reativas |

## Início rápido

### 1. Instalar o agente de ambiente de trabalho

**Windows 10/11 x64** (PowerShell):

```powershell
irm https://raw.githubusercontent.com/ersinkoc/phonebox/main/setup.ps1 | iex
```

**Linux ou macOS**:

```sh
curl -fsSL https://raw.githubusercontent.com/ersinkoc/phonebox/main/setup.sh | bash
```

As definições abrem em <http://127.0.0.1:8765>. Consulte o [guia de instalação](SETUP.md).

### 2. Ligar o telemóvel

| USB | Apenas Wi-Fi |
|---|---|
| Ative **Opções de programador → Depuração USB** e ligue o cabo. | Instale o APK da [última versão](https://github.com/ersinkoc/phonebox/releases/latest), ative **Wi-Fi & Tailscale** e leia o código QR. |

### 3. Personalizar

Abra <http://127.0.0.1:8765>, escolha um modelo em **Páginas**, organize os widgets na grelha 12×6 e clique em **Guardar**.

## Documentação

| Guia | Conteúdo |
|---|---|
| [Instalação e ligações](SETUP.md) | Opções, USB, Wi-Fi, Tailscale, atualizações e resolução de problemas |
| [Guia do utilizador](GUIDE.md) | Modelos, widgets, integrações de IA, editor, webhooks e regras |
| [Aparência](APPEARANCE.md) | Tipos de letra, superfícies, predefinições e pré-visualização |
| [Control Deck](CONTROL-DECK.md) | Áudio, multimédia, OBS, atalhos e tarefas |
| [Desenvolvimento](DEVELOPMENT.md) | Arquitetura, demonstração local, compilação e testes |
| [Privacidade](../PRIVACY.md) | Ligações de saída e segurança |

## Licença

[MIT](../LICENSE)
