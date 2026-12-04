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
  <a href="README.uk.md">Українська</a> ·
  <a href="README.hi.md">हिन्दी</a> ·
  <a href="README.cs.md">Čeština</a> ·
  <b>العربية</b> ·
  <a href="README.zh-Hant.md">中文（繁體）</a>
</p>

<p align="center" dir="rtl"><b>حوّل iPad أو iPhone أو هاتف Android قديمًا إلى لوحة مكتبية لجهاز Mac.</b><br>
إحصاءات Mac وجلسات Claude Code وحصصه والموسيقى والتحكّم باللمس عبر Wi-Fi أو USB.</p>

<p align="center"><a href="https://github.com/Radux04/PhoneBox/releases"><b>تنزيل لأجهزة Mac</b></a></p>

<p align="center">
  <a href="https://github.com/Radux04/PhoneBox/actions/workflows/build.yml"><img src="https://github.com/Radux04/PhoneBox/actions/workflows/build.yml/badge.svg" alt="build"></a>
  <img src="https://img.shields.io/badge/macOS-15%2B-000000" alt="macOS 15+">
  <img src="https://img.shields.io/badge/iOS%20%C2%B7%20iPadOS-15%2B-000000" alt="iOS / iPadOS 15+">
  <img src="https://img.shields.io/badge/Android-5%2B-3ddc84" alt="Android 5+">
  <a href="../LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue" alt="MIT"></a>
</p>

<p align="center"><img src="screenshots/ipad.jpg" width="900" alt="اللوحة على iPad. اسم جهاز Mac مموّه."><br>
<sub>اللوحة على iPad. اسم جهاز Mac مموّه.</sub></p>

يستند هذا المستودع إلى [ersinkoc/phonebox](https://github.com/ersinkoc/phonebox)، ويضيف تطبيق Mac أصليًا وتخطيطًا لجهاز iPad ومظهر macOS للوحة.

## الجديد

- **تطبيق Mac أصلي** في شريط القوائم، مكتوب بلغة Swift: محرّر صفحات بمعاينة مباشرة، وصفحات مستقلة للهاتف (12 × 6) وiPad (12 × 10)، وتحديثات موقّعة. واجهته بالإيطالية.
- **سمة macOS:** خلفية سوداء ومربعات بأسلوب Liquid Glass، فقط أثناء اتصال جهاز Mac.
- **Dock:** التطبيقات المفتوحة على Mac؛ تشير النقطة إلى التطبيق الأمامي، واللمس ينقل التطبيق إلى الأمام.
- **الموسيقى وSpotify** مع الأغلفة ومستوى الصوت. على iPad وiPhone تشبه عناصر التحكّم Apple Music، مع شريط صوت عمودي وحجم قابل للضبط.
- **Claude Code:** الحصص والجلسات الجارية وطلبات الإذن التي تجيب عنها من اللوحة.
- **يتبع شاشة Mac:** تنطفئ اللوحة وتضيء معها (معطّل في البداية).

## التثبيت على Mac

1. يلزم **macOS 15 أو أحدث**. نزّل ملف zip من [GitHub Releases](https://github.com/Radux04/PhoneBox/releases) وتحقّق من SHA-256.
2. فكّ الضغط وانقل **PhoneBox Native.app** إلى التطبيقات ثم افتحه.
3. التطبيق **غير موثّق من Apple**: اسمح به في **إعدادات النظام › الخصوصية والأمن › الفتح على أي حال**. لم يُشغَّل إصدار Intel قط.

- **iPad أو iPhone:** أنشئ التطبيق باستخدام Xcode ([ios/PhoneBox](../ios/PhoneBox/README.md)). في إعدادات تطبيق Mac فعّل **Consenti il collegamento via Wi-Fi** ثم اختر **Associa un dispositivo…** وامسح الرمز.
- **Android:** ثبّت adb وفعّل تصحيح USB ووصّل الكابل. للميزات الجديدة أنشئ التطبيق من هذا المصدر.

مع حساب مطوّر Apple مجاني يجب إعادة تثبيت تطبيق iOS كل 7 أيام.

لا يتضمّن تطبيق Mac بعدُ Docker وOBS وHome Assistant وDiscord وتكاملات أخرى من الوكيل الأصلي.

## الوكيل الأصلي (Windows وLinux وmacOS)

يصف ما يلي المشروع الأصلي. تثبّت أوامره إصداراته هو، دون الميزات المذكورة أعلاه.

<p align="center"><img src="hero-0.6.png" width="900" alt="ثلاثة هواتف Android تعرض صفحات الأتمتة والصفحة الرئيسية والمخطّط في PhoneBox"></p>

## ما يمكنك فعله

- راقب المعالج وبطاقة الرسومات والذاكرة والأقراص والشبكة والعمليات الجارية.
- تابع جلسات Claude وCodex وحدود استخدام الذكاء الاصطناعي ومراجعات GitHub وحالة التكامل المستمر.
- شغّل الاختصارات ووحدات الماكرو، واضبط الصوت وتحكّم في OBS عبر Control Deck.
- اعرض الساعات والطقس والتقويمات والملاحظات والوسائط وأدوات تحكّم Home Assistant.
- أنشئ صفحاتك وأدواتك في المحرّر المرئي وعاين التغييرات قبل حفظها.

<p align="center"><a href="tour-0.6.mp4"><img src="tour-0.6.gif" width="780" alt="جولة في PhoneBox تعرض الإشعارات وطلبات الإذن والتبديل التلقائي بين الصفحات"></a><br>
<sub>جولة ببيانات تجريبية تعرض الإشعارات وطلبات الإذن والتبديل التلقائي بين الصفحات. <a href="tour-0.6.mp4">شاهد فيديو MP4</a></sub></p>

## البداية السريعة

تحتاج إلى هاتف يعمل بنظام Android 5.0 أو أحدث (يُفضّل Android 6 أو أحدث) وحاسوب مدعوم. يتضمّن الوكيل بيئة تشغيل ‎.NET.

### 1. تثبيت وكيل الحاسوب

في Windows 10 أو 11 بمعمارية x64، نفّذ الأمر التالي في PowerShell.

```powershell
irm https://raw.githubusercontent.com/ersinkoc/phonebox/main/setup.ps1 | iex
```

في Linux أو macOS، نفّذ الأمر التالي من حسابك العادي.

```sh
curl -fsSL https://raw.githubusercontent.com/ersinkoc/phonebox/main/setup.sh | bash
```

يتحقّق برنامج الإعداد من المجموع الاختباري للإصدار ويفتح الإعدادات. يمكنه أيضًا تثبيت تطبيق الهاتف عبر USB. شغّله مجددًا للتحديث أو الإصلاح مع الاحتفاظ بالإعدادات والأجهزة المقترنة.

### 2. توصيل الهاتف

افتح صفحة الإعدادات من منطقة الإعلام في Windows أو انتقل إلى العنوان التالي. <http://127.0.0.1:8765>

- عبر USB، فعّل تصحيح أخطاء USB على الهاتف ووصّل كابل بيانات واسمح للحاسوب بالاتصال. ثبّت التطبيق من برنامج الإعداد أو من زر تثبيت تطبيق الهاتف في محرّر الإعدادات.
- عبر Wi-Fi، ثبّت ملف APK من أحدث إصدار. فعّل Wi-Fi في إعدادات الوكيل، ثم احفظ الإعدادات وأعد تشغيله. اختر إقران هاتف عبر Wi-Fi، وامسح رمز QR وتحقّق من تطابق رمز التحقّق على الجهازين.

## الخصوصية والأمن

يوصل PhoneBox الهاتف بالحاسوب مباشرة. لا يتطلّب حسابًا ولا يرسل بيانات قياس الاستخدام. تتّصل بعض الأدوات الاختيارية بالخدمات التي تضبطها.

## الوثائق

- [التركيب والتوقيع وحل المشاكل](SETUP.md)
- [دليل المستعمل ومعرض العناصر](GUIDE.md)
- [المواضيع والخطوط والتبصير](APPEARANCE.md)
- [Control Deck دليل](CONTROL-DECK.md)
- [التطوير والاختبار](DEVELOPMENT.md)
- [سياسة الخصوصية](../PRIVACY.md)
- [سجل التغييرات](../CHANGELOG.md)

## الترخيص

[يُوزّع PhoneBox بموجب ترخيص MIT.](../LICENSE)
