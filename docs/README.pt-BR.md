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
  <b>Português (Brasil)</b> ·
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

<p align="center"><b>Transforme um iPad, um iPhone ou um Android antigo em um painel de mesa para o seu Mac.</b><br>
Estatísticas do Mac, sessões e cotas do Claude Code, música e controles por toque via Wi-Fi ou USB.</p>

<p align="center"><a href="https://github.com/Radux04/PhoneBox/releases"><b>Baixar para Mac</b></a></p>

<p align="center">
  <a href="https://github.com/Radux04/PhoneBox/actions/workflows/build.yml"><img src="https://github.com/Radux04/PhoneBox/actions/workflows/build.yml/badge.svg" alt="build"></a>
  <img src="https://img.shields.io/badge/macOS-15%2B-000000" alt="macOS 15+">
  <img src="https://img.shields.io/badge/iOS%20%C2%B7%20iPadOS-15%2B-000000" alt="iOS / iPadOS 15+">
  <img src="https://img.shields.io/badge/Android-5%2B-3ddc84" alt="Android 5+">
  <a href="../LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue" alt="MIT"></a>
</p>

<p align="center"><img src="screenshots/ipad.jpg" width="900" alt="O painel em um iPad. O nome do Mac está desfocado."><br>
<sub>O painel em um iPad. O nome do Mac está desfocado.</sub></p>

Este repositório é baseado em [ersinkoc/phonebox](https://github.com/ersinkoc/phonebox). Ele acrescenta um app nativo para Mac, um layout para iPad e um visual macOS para o painel.

## Novidades

- **App nativo para Mac** na barra de menus, em Swift: editor de páginas com prévia ao vivo, páginas próprias para celular (12 × 6) e iPad (12 × 10), atualizações assinadas. A interface está em italiano.
- **Tema macOS:** fundo preto e blocos no estilo Liquid Glass, só enquanto um Mac está conectado.
- **Dock:** os apps abertos no Mac; um ponto marca o que está na frente e um toque traz um app para a frente.
- **Música e Spotify** com capas e volume. No iPad e no iPhone os controles lembram o Apple Music, com volume vertical e tamanho ajustável.
- **Claude Code:** cotas, sessões em andamento e pedidos de permissão respondidos pelo painel.
- **Acompanha a tela do Mac:** o painel apaga e acende com ela (desativado no início).

## Instalação no Mac

1. É preciso ter **macOS 15 ou mais recente**. Baixe o zip das [GitHub Releases](https://github.com/Radux04/PhoneBox/releases) e confira o SHA-256.
2. Descompacte, mova **PhoneBox Native.app** para Aplicativos e abra.
3. O app **não é notarizado**: permita-o em **Ajustes do Sistema › Privacidade e Segurança › Abrir Mesmo Assim**. A versão Intel nunca foi executada.

- **iPad ou iPhone:** compile o app com o Xcode ([ios/PhoneBox](../ios/PhoneBox/README.md)). Nos ajustes do app do Mac ative **Consenti il collegamento via Wi-Fi**, escolha **Associa un dispositivo…** e escaneie o código.
- **Android:** instale o adb, ative a depuração USB e conecte o cabo. Para as novidades, compile o app a partir deste código.

Com uma conta gratuita de desenvolvedor Apple, o app iOS precisa ser reinstalado a cada 7 dias.

O app do Mac ainda não tem Docker, OBS, Home Assistant, Discord nem outras integrações do agente original.

## Agente original (Windows, Linux, macOS)

Daqui em diante é descrito o projeto original. Seus comandos instalam as versões dele, sem as funções acima.

<p align="center"><img src="hero-0.6.png" width="900" alt="PhoneBox mostrando as páginas de automação, home e planner em três telefones Android"></p>

## O que você pode fazer

- Monitore CPU, GPU, memória, discos, rede e processos em execução.
- Acompanhe sessões do Claude e do Codex, cotas de IA, revisões do GitHub e o status da CI.
- Execute atalhos e macros, ajuste o áudio e controle o OBS com o Control Deck.
- Mostrar relógios, tempo, calendários, notas, mídia e controles Home Assistant.
- Monte páginas e widgets no editor visual e visualize as mudanças antes de salvar.

<p align="center"><a href="tour-0.6.mp4"><img src="tour-0.6.gif" width="780" alt="PhoneBox tour mostrando notificações, solicitações de permissão e troca automática de página"></a><br>
<sub>Dados de demonstração: notificações, solicitações de permissão e troca automática de página. <a href="tour-0.6.mp4">Assista ao MP4</a></sub></p>

## Quick start

Use um telefone Android 5.0 ou posterior (recomenda-se o Android 6 ou posterior) e um computador com suporte.O agente inclui o tempo de execução do .NET.

### 1. Instalar o agente de desktop

No Windows 10/11 x64, execute o comando abaixo no PowerShell.

```powershell
irm https://raw.githubusercontent.com/ersinkoc/phonebox/main/setup.ps1 | iex
```

No Linux ou macOS, execute o comando abaixo com seu usuário normal.

```sh
curl -fsSL https://raw.githubusercontent.com/ersinkoc/phonebox/main/setup.sh | bash
```

O instalador verifica a soma de verificação da versão e abre a página de configurações. Ele também pode instalar o aplicativo do celular via USB. Execute-o novamente para atualizar ou reparar a instalação, mantendo configurações e pareamentos.

### 2. Conecte o telefone

Abra a página de configurações na bandeja Windows ou visite o endereço abaixo. <http://127.0.0.1:8765>

- USB. Ative a depuração USB no celular, conecte um cabo de dados e autorize o computador. Use o instalador ou o botão de instalação do aplicativo no editor de configurações.
- Wi-Fi. Instale o APK da versão mais recente. Ative o Wi-Fi nas configurações do agente, salve e reinicie. Selecione o pareamento via Wi-Fi, leia o código QR e confirme que o mesmo código aparece nos dois dispositivos.

## Privacidade e segurança

O PhoneBox conecta o celular e o computador diretamente. Ele dispensa conta e não envia telemetria. Alguns widgets opcionais se conectam aos serviços que você configurar.

## Documentação

- [Instalação, assinatura e solução de problemas](SETUP.md)
- [Guia do usuário e galeria de widgets](GUIDE.md)
- [Temas, fontes e visualização](APPEARANCE.md)
- [Guia de Control Deck](CONTROL-DECK.md)
- [Desenvolvimento e testes](DEVELOPMENT.md)
- [Política de privacidade](../PRIVACY.md)
- [Changelog](../CHANGELOG.md)

## Licença

[PhoneBox é lançado sob a licença MIT.](../LICENSE)
