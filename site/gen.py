"""Writes the pages of the site. English and Arabic live side by side here, so neither falls behind. Run it after every change."""
import pathlib
HERE = pathlib.Path(__file__).parent
MAIL = "mustafanabilinvesting@gmail.com"

def two(tag, en, ar, attrs=""):
    a = f" {attrs}" if attrs else ""
    return f'<{tag}{a} data-l="en">{en}</{tag}><{tag}{a} data-l="ar" lang="ar" dir="rtl" hidden>{ar}</{tag}>'

def page(path, title, title_ar, text, body, scripts=""):
    up = "../" * path.count("/")
    (HERE / path).write_text(f'''<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title data-en="{title}" data-ar="{title_ar}">{title}</title>
<meta name="description" content="{text}">
<meta property="og:title" content="{title}"><meta property="og:description" content="{text}"><meta property="og:type" content="website">
<meta property="og:image" content="https://mustafanabilios.github.io/Merula/assets/og.jpg"><meta name="twitter:card" content="summary_large_image">
<meta name="color-scheme" content="light dark"><meta name="theme-color" content="#F7F1E5" media="(prefers-color-scheme: light)"><meta name="theme-color" content="#0B0C10" media="(prefers-color-scheme: dark)">
<link rel="icon" href="{up}assets/favicon.png"><link rel="apple-touch-icon" href="{up}assets/touch.png">
<link rel="stylesheet" href="{up}assets/style.css">
</head>
<body>
<header class="wrap"><a class="brand" href="{up or './'}"><img src="{up}assets/icon.png" alt="" width="40" height="40"><span>merula</span></a><button class="lang" type="button" lang="ar">العربية</button></header>
<main class="wrap">
{body}
</main>
<footer class="wrap"><span>© 2026 Merula</span><a href="{up}privacy/">{two("span", "Privacy", "الخصوصية")}</a><a href="{up}support/">{two("span", "Help and contact", "المساعدة والتواصل")}</a></footer>
{scripts}<script src="{up}assets/page.js"></script>
</body>
</html>
''')

FORMATS = ["MKV", "MP4", "MOV", "AVI", "WebM", "TS", "WMV", "FLV", "MPEG", "M4V", "MP3", "FLAC", "OGG", "SRT", "ASS", "VTT"]

def row(picture, alt, title, title_ar, text, text_ar, flip=False, extra=""):
    return f'''<section class="row{' flip' if flip else ''}"><div class="pic"><img src="assets/{picture}" alt="{alt}" width="1280" height="960" loading="lazy"></div>
<div>{two("h2", title, title_ar)}{two("p", text, text_ar, 'class="lead"')}{extra}</div></section>'''

page("index.html", "Merula: the video player that finds the subtitles", "ميرولا: مشغّل الفيديو الذي يجد الترجمة", "A video player for iPhone, iPhone Duo and iPad. Plays MKV, MP4, AVI, WebM and more, finds subtitles in your language and remembers where you stopped.", f'''<section class="hero"><div>
{two("h1", "Press play. Leave the rest to the bird.", "اضغط تشغيل، واترك الباقي للشحرور.")}
{two("p", "Merula is a video player for iPhone, iPhone Duo and iPad. It opens the files you already have, finds subtitles in your language, and remembers the second you stopped at.", "ميرولا مشغّل فيديو للآيفون وiPhone Duo والآيباد. يفتح الملفات الموجودة لديك، ويجد الترجمة بلغتك، ويتذكر الثانية التي توقفت عندها.", 'class="lead"')}
{two("p", "Coming soon to the App Store", "قريبًا على App Store", 'class="soon"')}
</div><div class="stage"><canvas id="bird" role="img" aria-label="Merula, a blackbird whose beak is a play button"></canvas></div></section>
''' + row("shot-player.jpg", "A film playing in Merula with Arabic subtitles", "Plays what you have", "كل ما لديك يعمل هنا", "Nothing to convert and nothing to copy. A film stays where it is: on your phone, in a folder, on a drive or on your own server.", "بلا تحويل وبلا نسخ. يبقى الفيلم في مكانه: على هاتفك، أو في مجلد، أو على قرص، أو على خادمك.", extra='<ul class="formats">' + "".join(f"<li>{f}</li>" for f in FORMATS) + "</ul>")
 + row("shot-subtitles.jpg", "The subtitle panel in Merula", "Subtitles come to you", "الترجمة تأتي إليك", "Choose the language you read once. When a film opens, Merula looks inside it, next to it, and then online at OpenSubtitles and SubDL. Lines too early or too late? Move them while you watch.", "اختر لغة القراءة مرة واحدة. عند فتح الفيلم تبحث ميرولا داخله، ثم بجانبه، ثم على الإنترنت في OpenSubtitles وSubDL. السطور متقدمة أو متأخرة؟ عدّلها وأنت تشاهد.", True)
 + row("shot-duo.jpg", "Merula on a half-folded iPhone Duo, the film above and the controls below", "Made for iPhone Duo and iPad", "مصمّم لـ iPhone Duo والآيباد", "Stand a half-open iPhone Duo on the table: the film plays above the fold, and the controls lie flat below it. On iPad, everything has room to breathe.", "أوقف iPhone Duo نصف مفتوح على الطاولة: الفيلم فوق الطيّة، وأزرار التحكم أمامك تحتها. وعلى الآيباد يأخذ كل شيء مساحته.")
 + f'''<section class="points"><div>{two("h3", "Always where you left off", "تكمل من حيث توقفت")}{two("p", "Close any film at any time. It comes back at the same second.", "أغلق أي فيلم متى شئت، ويعود من الثانية نفسها.")}</div>
<div>{two("h3", "Everything under your thumb", "كل شيء تحت إبهامك")}{two("p", "Swipe to jump, tap the middle to pause, tap twice at a side to skip, hold for double speed.", "اسحب للتنقل، والمس المنتصف للإيقاف، ومرتين على الجانب للتخطي، واضغط مطوّلًا للسرعة المضاعفة.")}</div>
<div>{two("h3", "No ads. No account. No tracking.", "بلا إعلانات. بلا حساب. بلا تتبّع.")}{two("p", "Your videos are never uploaded anywhere.", "فيديوهاتك لا تُرفع إلى أي مكان.")}</div></section>''', '<script src="assets/word.js"></script><script src="assets/bird.js"></script>')

def article(en, ar):
    return f'<article class="page" data-l="en">{en}</article><article class="page" data-l="ar" lang="ar" dir="rtl" hidden>{ar}</article>'

page("privacy/index.html", "Privacy policy | Merula", "سياسة الخصوصية | ميرولا", "What Merula keeps on your device, and the little it sends when you let it look for subtitles.", article(f'''
<h1>Privacy policy</h1><p>Effective 31 December 2026. This policy covers the Merula app for iPhone and iPad and this website.</p>
<p><strong>In short:</strong> Merula has no account, no ads, no analytics and no tracking. Your videos, your library and your history stay on your device. We do not run a server that receives anything about you.</p>
<h2>What stays on your device</h2><ul><li>Your videos and music. Merula plays them where they are and never uploads them.</li><li>Your library, watch history, the position in each video, subtitles and settings.</li><li>If you enter your own key or sign in to OpenSubtitles, the key or sign-in token is kept in the iOS Keychain on that device. Your password is used once to sign in and is not stored.</li></ul>
<h2>What is sent, and only when a feature needs it</h2><ul>
<li><strong>Looking for subtitles.</strong> If you leave “Find Subtitles Online” on, or search yourself, Merula sends the title of the film or episode, its year, season and episode number, a short fingerprint calculated from the file, and the languages you read to <a href="https://www.opensubtitles.com/en/privacy">OpenSubtitles</a>, and the title, year, season, episode and languages to <a href="https://subdl.com">SubDL</a>. Like every website, these services also see your IP address. The video itself is never sent. Merula explains this before the first search, and you can turn it off at any time in Settings, under Subtitles.</li>
<li><strong>Pictures for films.</strong> If this feature is available in your version and you turn it on, the title is sent to The Movie Database (TMDB) to get a picture and a description. It is off by default.</li>
<li><strong>Links you open.</strong> When you open the address of a video, your device connects to that address, as a browser would.</li></ul>
<h2>Sending and receiving with Barq</h2><p>Barq, a part of Merula since version 1.1, sends the files you choose straight from your device to the phone, tablet or computer you choose. Nothing passes through a server of ours or of anyone else, and we learn nothing about it. While Barq is open, devices nearby can see the name you gave yourself in it. Received films and other files stay in Merula’s folder on your device, received photos go to your photo library. Barq asks for access only when it needs it: to the local network to find the other device, to the camera to read the code on an Android phone, and to your photos if you choose to move all of them to another phone. A list of past transfers is kept on your device, and you can clear it in Barq.</p>
<p>We ask these services only for what you asked for, and use the answers only to show it to you. Their own privacy policies apply to what they receive. We do not receive a copy, and we do not sell or share data with anyone.</p>
<h2>Apple</h2><p>If you share analytics with app developers in the settings of your iPhone or iPad, Apple may give us anonymous crash reports and usage figures. You decide this in Settings, under Privacy &amp; Security.</p>
<h2>Keeping and deleting</h2><p>Everything Merula keeps is in the app on your device. “Clear Watch History” in Settings, under Privacy, removes your history. Deleting the app deletes everything it kept. Because we hold no data about you, there is nothing for us to delete. To ask OpenSubtitles or SubDL about data they hold, contact them directly.</p>
<h2>Children</h2><p>Merula is a player for your own files. It does not knowingly collect information from anyone, including children.</p>
<h2>This website</h2><p>The site is hosted by GitHub Pages, so GitHub sees your IP address when you visit. It loads nothing from anyone else, sets no cookies and has no analytics.</p>
<h2>Changes and contact</h2><p>If this policy changes, the new version appears here with a new date. Questions: <a href="mailto:{MAIL}">{MAIL}</a>.</p>''', f'''
<h1>سياسة الخصوصية</h1><p>سارية من 31 ديسمبر 2026. تشمل هذه السياسة تطبيق ميرولا للآيفون والآيباد وهذا الموقع.</p>
<p><strong>باختصار:</strong> لا حساب في ميرولا ولا إعلانات ولا تحليلات ولا تتبّع. فيديوهاتك ومكتبتك وسجلّك تبقى على جهازك. وليس لدينا خادم يستقبل أي شيء عنك.</p>
<h2>ما يبقى على جهازك</h2><ul><li>فيديوهاتك وموسيقاك. تشغّلها ميرولا من مكانها ولا ترفعها أبدًا.</li><li>مكتبتك وسجل المشاهدة وموضعك في كل فيديو والترجمات والإعدادات.</li><li>إن أدخلت مفتاحًا خاصًا بك أو سجّلت الدخول إلى OpenSubtitles، يُحفظ المفتاح أو رمز الدخول في سلسلة مفاتيح iOS على ذلك الجهاز. تُستخدم كلمة المرور مرة واحدة لتسجيل الدخول ولا تُحفظ.</li></ul>
<h2>ما يُرسل، وفقط عندما تحتاجه الميزة</h2><ul>
<li><strong>البحث عن الترجمة.</strong> إن تركت «البحث عن ترجمات على الإنترنت» مفعّلًا، أو بحثت بنفسك، ترسل ميرولا عنوان الفيلم أو الحلقة والسنة ورقم الموسم والحلقة وبصمة قصيرة محسوبة من الملف واللغات التي تقرأ بها إلى <a href="https://www.opensubtitles.com/en/privacy">OpenSubtitles</a>، والعنوان والسنة والموسم والحلقة واللغات إلى <a href="https://subdl.com">SubDL</a>. وكأي موقع، ترى هذه الخدمات عنوان IP الخاص بك. أما الفيديو نفسه فلا يُرسل أبدًا. تشرح ميرولا ذلك قبل أول بحث، ويمكنك إيقافه متى شئت من الإعدادات، ثم الترجمة.</li>
<li><strong>صور الأفلام.</strong> إن كانت هذه الميزة متاحة في إصدارك وفعّلتها، يُرسل العنوان إلى The Movie Database (TMDB) لإحضار صورة ووصف. وهي متوقفة افتراضيًا.</li>
<li><strong>الروابط التي تفتحها.</strong> عندما تفتح عنوان فيديو يتصل جهازك بذلك العنوان كما يفعل المتصفح.</li></ul>
<h2>الإرسال والاستقبال عبر برق</h2><p>برق جزء من ميرولا منذ الإصدار 1.1، ويرسل الملفات التي تختارها من جهازك مباشرة إلى الهاتف أو الجهاز اللوحي أو الكمبيوتر الذي تختاره. لا يمر شيء بخادم لنا أو لغيرنا، ولا نعرف عنه شيئًا. وما دام برق مفتوحًا ترى الأجهزة القريبة الاسم الذي كتبته فيه. تبقى الأفلام والملفات المستلمة في مجلد ميرولا على جهازك، وتذهب الصور المستلمة إلى مكتبة صورك. لا يطلب برق الإذن إلا عند الحاجة: الشبكة المحلية ليجد الجهاز الآخر، والكاميرا لقراءة الرمز على هاتف أندرويد، وصورك إن اخترت نقلها كلها إلى هاتف آخر. وتُحفظ قائمة بعمليات النقل السابقة على جهازك، ويمكنك مسحها من داخل برق.</p>
<p>نطلب من هذه الخدمات ما طلبته أنت فقط، ونستخدم الإجابة لعرضها عليك فقط. وتنطبق سياسات خصوصيتها على ما يصلها. لا تصلنا نسخة من ذلك، ولا نبيع أي بيانات ولا نشاركها مع أحد.</p>
<h2>آبل</h2><p>إن كنت تشارك التحليلات مع مطوّري التطبيقات في إعدادات جهازك، فقد تعطينا آبل تقارير أعطال وأرقام استخدام مجهولة الهوية. القرار لك في الإعدادات، ثم الخصوصية والأمن.</p>
<h2>الحفظ والحذف</h2><p>كل ما تحفظه ميرولا موجود داخل التطبيق على جهازك. يمحو «مسح سجل المشاهدة» في الإعدادات، ثم الخصوصية، سجلّك. وحذف التطبيق يحذف كل ما حفظه. ولأننا لا نملك بيانات عنك، فلا شيء لدينا نحذفه. للسؤال عن بيانات لدى OpenSubtitles أو SubDL تواصل معهما مباشرة.</p>
<h2>الأطفال</h2><p>ميرولا مشغّل لملفاتك أنت، ولا يجمع عن قصد معلومات من أي أحد، بمن في ذلك الأطفال.</p>
<h2>هذا الموقع</h2><p>يُستضاف الموقع على GitHub Pages، فترى GitHub عنوان IP عند زيارتك. لا يحمّل الموقع شيئًا من جهة أخرى، ولا يستخدم ملفات تعريف ارتباط ولا تحليلات.</p>
<h2>التغييرات والتواصل</h2><p>إذا تغيّرت هذه السياسة تظهر النسخة الجديدة هنا بتاريخ جديد. للأسئلة: <a href="mailto:{MAIL}">{MAIL}</a>.</p>'''))

page("support/index.html", "Help and contact | Merula", "المساعدة والتواصل | ميرولا", "Answers to common questions about Merula, and how to reach us.", article(f'''
<h1>Help and contact</h1><p>Write to <a href="mailto:{MAIL}?subject=Merula">{MAIL}</a>. It helps to say which iPhone or iPad you use, and what kind of file it is about. In the player, tap More, then About This Video, to see the details of a file.</p>
<h2>How do I add videos?</h2><p>Tap the plus sign on the first screen. Choose files, add a whole folder, or open the address of a video. You can also share a video from another app and choose Merula. Files stay where they are.</p>
<h2>How do I send a film to another phone?</h2><p>Touch and hold the film in your library and choose Send with Barq. Its subtitles go along. On the other iPhone or iPad, open Barq in the settings of Merula, or the free Barq app, and tap Receive. For an Android phone, tap “It’s an Android phone” and point the camera at the code that Barq shows there. A computer or a phone without the app can use its browser. Turn Wi‑Fi on, on both; no internet is needed.</p>
<h2>How do subtitles work?</h2><p>Choose your main language in Settings, under Subtitles. When a film opens, Merula looks inside the video, then next to it, then online. If the match is not certain, it shows you what it found and you pick. The name of the file matters: a name like “Low Tide 2024” finds more than “video1”.</p>
<h2>The subtitles come too early or too late</h2><p>Tap Subtitles in the player and use Timing. Your correction is remembered for that video.</p>
<h2>A video will not play</h2><p>Make sure it has finished downloading, then try again. Films bought or rented in another app are protected and only play there. If a file plays elsewhere but not in Merula, write to us with its type.</p>
<h2>How do I use it on a table with iPhone Duo?</h2><p>Open a film, fold the phone half way and stand it up. The film moves above the fold and the controls below it.</p>
<h2>How do I delete my history?</h2><p>Settings, Privacy, Clear Watch History.</p>''', f'''
<h1>المساعدة والتواصل</h1><p>راسلنا على <a href="mailto:{MAIL}?subject=Merula">{MAIL}</a>. يساعدنا أن تذكر نوع جهازك ونوع الملف. ولرؤية تفاصيل أي ملف، اضغط «المزيد» في المشغّل ثم «عن هذا الفيديو».</p>
<h2>كيف أضيف الفيديوهات؟</h2><p>اضغط علامة الزائد في الشاشة الأولى. اختر ملفات، أو أضف مجلدًا كاملًا، أو افتح عنوان فيديو. ويمكنك أيضًا مشاركة فيديو من تطبيق آخر واختيار ميرولا. تبقى الملفات في مكانها.</p>
<h2>كيف أرسل فيلمًا إلى هاتف آخر؟</h2><p>المس الفيلم في مكتبتك مطوّلًا واختر «أرسل عبر برق»، وتذهب ترجمته معه. على الآيفون أو الآيباد الآخر افتح برق من إعدادات ميرولا، أو تطبيق برق المجاني، واضغط «استقبال». ومع هاتف أندرويد وجّه الكاميرا إلى الرمز الذي يعرضه برق هناك. ويمكن للكمبيوتر أو لأي هاتف بلا التطبيق استخدام المتصفح. شغّل Wi‑Fi على الجهازين، ولا حاجة إلى الإنترنت.</p>
<h2>كيف تعمل الترجمة؟</h2><p>اختر لغتك الأساسية من الإعدادات، ثم الترجمة. عند فتح الفيلم تبحث ميرولا داخل الفيديو، ثم بجانبه، ثم على الإنترنت. وإن لم يكن التطابق مؤكدًا تعرض لك ما وجدته لتختار. اسم الملف مهم: اسم مثل “Low Tide 2024” يعطي نتائج أكثر من “video1”.</p>
<h2>الترجمة متقدمة أو متأخرة</h2><p>اضغط «الترجمة» في المشغّل واستخدم «التوقيت». يُحفظ تعديلك لذلك الفيديو.</p>
<h2>الفيديو لا يعمل</h2><p>تأكد من اكتمال تنزيله ثم حاول مجددًا. الأفلام المشتراة أو المستأجرة من تطبيق آخر محمية ولا تعمل إلا فيه. وإن كان الملف يعمل في مكان آخر ولا يعمل في ميرولا، فراسلنا واذكر نوعه.</p>
<h2>كيف أستخدمه على الطاولة مع iPhone Duo؟</h2><p>افتح فيلمًا، واطوِ الهاتف إلى نصفه وأوقفه. ينتقل الفيلم فوق الطيّة وأزرار التحكم تحتها.</p>
<h2>كيف أحذف سجل المشاهدة؟</h2><p>الإعدادات، ثم الخصوصية، ثم مسح سجل المشاهدة.</p>'''))
print("written")
