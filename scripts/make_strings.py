"""Builds the String Catalog. English is the key; Arabic is kept here so both can be read side by side."""
import json, sys
AR = {
"Adding %lld of %lld":"إضافة %lld من %lld","Play Next":"شغّله بعد هذا","Add to Queue":"أضف إلى قائمة الانتظار","Remove from Favorites":"أزل من المفضلة","Add to Favorites":"أضف إلى المفضلة",
"Mark as Not Watched":"لم أشاهده","Mark as Watched":"شاهدته","Details":"التفاصيل","Remove":"إزالة","Remove “%@”?":"إزالة «%@»؟","Remove from Library":"أزل من المكتبة",
"Delete the File Too":"احذف الملف أيضًا","Removing keeps the file in Merula’s folder. Deleting it can’t be undone.":"الإزالة تُبقي الملف في مجلد ميرولا. أما الحذف فلا رجعة فيه.",
"The original file stays where it is.":"يبقى الملف الأصلي في مكانه.","%@ left":"باقي %@","Watched":"شوهد","Favorite":"مفضّل","File not found":"الملف غير موجود",
"Resume %@":"أكمل %@","Resume":"أكمل","Play %@":"شغّل %@","Your Library":"مكتبتك","What are we watching tonight?":"ماذا نشاهد الليلة؟",
"Add a video from your phone, a drive or a server. It stays where it is, and Merula remembers where you stopped.":"أضف فيديو من هاتفك أو من قرص أو من خادم. يبقى في مكانه، وميرولا تتذكر أين توقفت.",
"Continue Watching":"أكمل المشاهدة","Recently Played":"شُغّل مؤخرًا","This link doesn’t work. Copy the whole address of the video, starting with https://":"هذا الرابط لا يعمل. انسخ عنوان الفيديو كاملًا، بدءًا من https://",
"The direct address of a video or a stream you’re allowed to watch.":"العنوان المباشر لفيديو أو بث يحق لك مشاهدته.","Kind":"النوع","Movie":"فيلم","TV Episode":"حلقة","Video":"فيديو","Series":"المسلسل",
"Season %lld":"الموسم %lld","Episode %lld":"الحلقة %lld","Add":"إضافة","Layout":"العرض","Grid":"شبكة","List":"قائمة","Sort By":"الترتيب حسب","Order":"الاتجاه","Ascending":"تصاعدي","Descending":"تنازلي",
"Select":"تحديد","View Options":"خيارات العرض","Date Added":"تاريخ الإضافة","Last Played":"آخر تشغيل","Title":"العنوان","Length":"المدة","File Size":"حجم الملف","Add Videos":"أضف فيديو",
"No favorites yet":"لا توجد مفضلات بعد","No music yet":"لا توجد موسيقى بعد","Nothing here yet":"لا شيء هنا بعد","Touch and hold any title, then choose Add to Favorites.":"المس أي عنوان مطوّلًا، ثم اختر «أضف إلى المفضلة».",
"Songs and recordings you add appear here.":"تظهر هنا الأغاني والتسجيلات التي تضيفها.","Videos you add appear here on their own.":"تظهر هنا الفيديوهات التي تضيفها تلقائيًا.",
"Merula’s Folder":"مجلد ميرولا","In the Files app. Anything you put there shows up here.":"في تطبيق الملفات. كل ما تضعه فيه يظهر هنا.","Kept up to date":"محدّث دائمًا","Remove Folder":"إزالة المجلد","Remove this folder?":"إزالة هذا المجلد؟",
"Its files stay where they are.":"تبقى ملفاته في مكانها.","This file can’t be played":"لا يمكن تشغيل هذا الملف","Shuffle":"عشوائي","Repeat":"تكرار","%@ of %@":"%@ من %@","Now playing: %@":"يُشغَّل الآن: %@","Stop":"إيقاف",
"Audio %lld":"الصوت %lld","Plays next":"سيُشغَّل بعد هذا","Added to the queue":"أُضيف إلى قائمة الانتظار","Picture Size":"حجم الصورة","Rotate Freely":"تدوير حر","Rotate":"تدوير","Live":"مباشر","Position":"الموضع",
"Unlock":"فتح القفل","Lock Screen":"قفل الشاشة","Screen locked":"الشاشة مقفلة","Ignores touches until you unlock":"يتجاهل اللمس حتى تفتح القفل","Pause":"إيقاف مؤقت","Watch Again":"شاهد مجددًا","Play":"تشغيل",
"Whole picture":"الصورة كاملة","Fill the screen":"ملء الشاشة","Stretch":"تمديد","Off":"بلا","Delete Subtitle":"حذف الترجمة","In the video":"داخل الفيديو","Search by Title":"ابحث بالعنوان","Cancel":"إلغاء",
"Looking for subtitles…":"نبحث عن ترجمة…","Getting the subtitle…":"نحضر الترجمة…","No subtitles found. Try searching by another title.":"لم نجد ترجمة. جرّب البحث بعنوان آخر.",
"None of these is a sure match. Pick the one closest to your file.":"لا تطابق مؤكدًا بينها. اختر الأقرب إلى اسم ملفك.","Found Online":"على الإنترنت","Find Online":"ابحث على الإنترنت","Choose a File":"اختر ملفًا",
"Second Subtitle":"ترجمة ثانية","Timing":"التوقيت","Text Size":"حجم الخط","Online subtitles need a key. Add one in Settings, under Subtitles.":"تحتاج الترجمة من الإنترنت إلى مفتاح. أضفه من الإعدادات، ثم الترجمة.",
"You’re offline. Subtitles you already have still work.":"أنت غير متصل. الترجمات الموجودة لديك ما زالت تعمل.","The daily limit is reached. Try again tomorrow, or add a file.":"وصلنا إلى الحد اليومي. حاول غدًا، أو أضف ملفًا.",
"The subtitle service isn’t answering. Try again in a moment.":"خدمة الترجمة لا تستجيب. حاول بعد قليل.","Delay":"التأخير","%@ seconds":"%@ ثانية","Resets to zero":"يعيده إلى الصفر",
"Lines too early? Press plus. Too late? Press minus.":"الترجمة تسبق الكلام؟ اضغط زائد. متأخرة؟ اضغط ناقص.","Saved for this video.":"حُفظ لهذا الفيديو.","Later by %@ seconds":"تأخير %@ ثانية","Earlier by %@ seconds":"تقديم %@ ثانية",
"This video has no sound.":"لا يوجد صوت في هذا الفيديو.","Sound Only":"الصوت فقط","Sound only":"الصوت فقط","Hides the picture and saves battery":"يخفي الصورة ويوفر البطارية","Sleep Timer":"مؤقت النوم","Frame by Frame":"صورة بصورة",
"Previous Frame":"الصورة السابقة","Next Frame":"الصورة التالية","Start from the Beginning":"ابدأ من الأول","Stop Repeating":"أوقف التكرار","Repeat until Here":"كرّر إلى هنا","Repeat from Here":"كرّر من هنا",
"When This Ends":"عندما ينتهي هذا","Nothing is waiting. Touch and hold a title in your library, then choose Add to Queue.":"لا شيء في الانتظار. المس أي عنوان في مكتبتك مطوّلًا، ثم اختر «أضف إلى قائمة الانتظار».",
"Player":"المشغّل","First picture after":"أول صورة بعد","Last jump took":"آخر انتقال استغرق","Interruptions":"التقطعات","Skipped frames":"الصور المتروكة","Picture":"الصورة","Frames per second":"الصور في الثانية",
"Color range":"مدى الألوان","Video format":"صيغة الفيديو","File type":"نوع الملف","Sound":"الصوت","Subtitles inside":"الترجمات داخله","Size":"الحجم","File name":"اسم الملف","Added":"أُضيف",
"Speed":"السرعة","More":"المزيد","Up Next":"التالي","About This Video":"عن هذا الفيديو","Find the File":"حدّد مكان الملف","Try Again":"حاول مجددًا","Close":"إغلاق","This file has moved":"انتقل هذا الملف من مكانه",
"Merula can’t open this file":"لا تستطيع ميرولا فتح هذا الملف","You’re offline":"أنت غير متصل بالإنترنت","The video isn’t answering":"الفيديو لا يستجيب","This video is protected":"هذا الفيديو محمي","We couldn’t play this video":"لم نتمكن من تشغيل هذا الفيديو",
"It was moved, renamed or deleted, or its drive isn’t connected. Show Merula where it is and you’ll continue from the same spot.":"نُقل أو تغيّر اسمه أو حُذف، أو أن القرص غير موصول. دلّ ميرولا على مكانه لتكمل من النقطة نفسها.",
"Pick the file again to give Merula permission.":"اختر الملف مرة أخرى لتمنح ميرولا الإذن.","Connect to the internet and try again. Your place is saved.":"اتصل بالإنترنت وحاول مجددًا. مكانك محفوظ.",
"The server is busy or the link has expired. Try again in a moment, or open a new link.":"الخادم مشغول أو انتهت صلاحية الرابط. حاول بعد قليل، أو افتح رابطًا جديدًا.","It can only be played in the app or store it came from.":"لا يعمل إلا في التطبيق أو المتجر الذي جاء منه.",
"The file may be damaged or not fully downloaded. Try again, or add a fresh copy.":"قد يكون الملف تالفًا أو لم يكتمل تنزيله. حاول مجددًا، أو أضف نسخة جديدة.","Loading":"جارٍ التحميل","Your device is full":"جهازك ممتلئ","Free up some space, then try again. Your place is saved.":"أفرغ بعض المساحة ثم حاول مجددًا. مكانك محفوظ.",
"Home":"الرئيسية","Library":"المكتبة","Search":"بحث","Choose Files":"اختر ملفات","Add a Folder":"أضف مجلدًا","Open a Link":"افتح رابطًا","OK":"حسنًا","“%@” isn’t a video or sound file":"«%@» ليس ملف فيديو أو صوت","“%@” can’t be opened":"لا يمكن فتح «%@»",
"This link doesn’t work":"هذا الرابط لا يعمل","Choose a video, a song, or a subtitle that belongs to a video in your library.":"اختر فيديو أو أغنية، أو ترجمة تخص فيديو في مكتبتك.","Make sure it has finished downloading, then add it again.":"تأكد من اكتمال تنزيله، ثم أضفه مرة أخرى.",
"Copy the whole address of the video, starting with https://":"انسخ عنوان الفيديو كاملًا، بدءًا من https://","All":"الكل","Movies":"أفلام","TV Shows":"مسلسلات","Videos":"فيديوهات","Audio":"الصوت","Recently Added":"أُضيف مؤخرًا","Favorites":"المفضلة","Folders":"المجلدات",
"Playback":"التشغيل","Play or Pause":"تشغيل أو إيقاف مؤقت","Back":"رجوع","Forward":"تقديم","Next":"التالي","Previous":"السابق","Change Picture Size":"غيّر حجم الصورة","Find anything in your library":"اعثر على أي شيء في مكتبتك",
"Search by title, series, singer or file name.":"ابحث بالعنوان أو المسلسل أو المغني أو اسم الملف.","Films, series, music":"أفلام، مسلسلات، موسيقى","Language":"اللغة","Same as Device":"مثل الجهاز","If Not Available":"إن لم تتوفر","None":"بلا",
"Turn On Automatically":"تشغيلها تلقائيًا","Look":"المظهر","Color":"اللون","Bold":"خط عريض","Background":"الخلفية","Height":"الارتفاع","Find Subtitles Online":"البحث عن ترجمات على الإنترنت","Subtitle Services":"خدمات الترجمة","Online":"الإنترنت",
"For films and series, Merula sends the title and a short fingerprint of the file to the subtitle service. Never the video itself.":"للأفلام والمسلسلات، ترسل ميرولا العنوان وبصمة قصيرة من الملف إلى خدمة الترجمة. ولا ترسل الفيديو نفسه أبدًا.",
"White":"أبيض","Yellow":"أصفر","Cream":"كريمي","Light Blue":"أزرق فاتح","See you tonight?":"نلتقي الليلة؟","Appearance":"المظهر","OpenSubtitles key":"مفتاح OpenSubtitles","SubDL key":"مفتاح SubDL","Your Own Keys":"مفاتيحك الخاصة",
"Optional. Free keys come from opensubtitles.com and subdl.com. They stay in this device’s Keychain.":"اختيارية. تحصل عليها مجانًا من opensubtitles.com و subdl.com، وتبقى في سلسلة مفاتيح هذا الجهاز.","Signed in":"الحساب","Sign Out":"تسجيل الخروج",
"User name":"اسم المستخدم","Password":"كلمة المرور","Sign In":"تسجيل الدخول","OpenSubtitles Account":"حساب OpenSubtitles","A free account allows more subtitles each day. Your password isn’t stored.":"الحساب المجاني يتيح ترجمات أكثر كل يوم. لا نحفظ كلمة مرورك.",
"Storage":"التخزين","The user name or password isn’t right.":"اسم المستخدم أو كلمة المرور غير صحيحة.","Couldn’t reach OpenSubtitles. Try again.":"تعذّر الوصول إلى OpenSubtitles. حاول مجددًا.","Preferred Language":"اللغة المفضلة","Original":"الأصلية",
"Used when a video has more than one sound track. A track you pick in the player is remembered for that video.":"تُستخدم عندما يحوي الفيديو أكثر من مسار صوتي. والمسار الذي تختاره في المشغّل يُحفظ لذلك الفيديو.","Privacy":"الخصوصية","About":"حول",
"Light":"فاتح","Dark":"داكن","Find Artwork Online":"البحث عن الصور على الإنترنت","Sends the title of a film or series to TMDB to get its picture and description.":"يرسل عنوان الفيلم أو المسلسل إلى TMDB ليحضر صورته ووصفه.","No folders yet":"لا توجد مجلدات بعد",
"Removing a folder never deletes its files.":"إزالة المجلد لا تحذف ملفاته أبدًا.","Look for New Files":"ابحث عن ملفات جديدة","Settings":"الإعدادات","Files in Merula’s Folder":"الملفات في مجلد ميرولا","Artwork":"الصور","Subtitles":"الترجمة","Free Space":"المساحة المتاحة",
"Videos you add from other places aren’t copied, so they don’t count here.":"الفيديوهات التي تضيفها من أماكن أخرى لا تُنسخ، لذلك لا تُحسب هنا.","Make Artwork Again":"أعد إنشاء الصور","Done":"تم","Clears the saved pictures and creates fresh ones.":"يمسح الصور المحفوظة وينشئ غيرها.",
"Everything stays on your device. There’s no account, no ads and no tracking.":"كل شيء يبقى على جهازك. لا حساب ولا إعلانات ولا تتبّع.","Finding subtitles sends a title and a file fingerprint, only if you leave it on.":"البحث عن الترجمة يرسل العنوان وبصمة الملف، فقط إذا تركته مفعّلًا.",
"Your videos are never uploaded.":"فيديوهاتك لا تُرفع إلى أي مكان.","Clear Watch History":"مسح سجل المشاهدة","Forgets what you played and where you stopped. Your library stays.":"ينسى ما شغّلته وأين توقفت. وتبقى مكتبتك كما هي.",
"Clear your watch history?":"مسح سجل المشاهدة؟","Every video will start from the beginning. This can’t be undone.":"سيبدأ كل فيديو من أوله. لا يمكن التراجع عن هذا.","Merula":"ميرولا","Version %@":"الإصدار %@","Acknowledgements":"شكر وتقدير",
"Continue Where I Stopped":"المتابعة من حيث توقفت","Play the Next Episode":"تشغيل الحلقة التالية","Skip Buttons":"أزرار التخطي","Picture in Picture":"صورة داخل صورة","Keep Playing in the Background":"متابعة التشغيل في الخلفية",
"Picture in Picture opens on its own when you leave Merula during a video.":"تفتح النافذة الصغيرة تلقائيًا عندما تخرج من ميرولا أثناء الفيديو.","Gestures":"الإيماءات","Swipe to Seek":"السحب للتنقل","Slow":"بطيء","Normal":"عادي","Fast":"سريع",
"Hold for Double Speed":"اضغط مطوّلًا للسرعة المضاعفة","Remember Playback Speed":"تذكّر سرعة التشغيل","Show Playback Details":"إظهار تفاصيل التشغيل","Advanced":"متقدم","Details appear in the player under More, then About This Video.":"تظهر التفاصيل في المشغّل تحت «المزيد»، ثم «عن هذا الفيديو».",
"Subtitles off":"أُوقفت الترجمة","Main Language":"اللغة الأساسية","Subtitles: %@":"الترجمة: %@","Subtitles found. Pick one under Subtitles.":"وجدنا ترجمات. اختر واحدة من «الترجمة».",
"When a film opens, Merula looks for the main language in the video, next to it and then online.":"عند فتح الفيلم تبحث ميرولا عن اللغة الأساسية داخل الفيديو، ثم بجانبه، ثم على الإنترنت.","%@ (signs only)":"%@ (اللافتات فقط)","%@ (with sounds)":"%@ (مع وصف الأصوات)","This subtitle file can’t be read":"لا يمكن قراءة ملف الترجمة هذا",
"Plays what you have":"كل ما لديك يعمل هنا","MKV, MP4, AVI, WebM and many more. Nothing to convert, nothing to wait for.":"‏MKV وMP4 وAVI وWebM وصيغ كثيرة غيرها. بلا تحويل وبلا انتظار.",
"Subtitles come to you":"الترجمة تأتي إليك","Open a film and Merula looks for subtitles in your language. Which one do you read?":"افتح الفيلم، وتبحث ميرولا عن ترجمة بلغتك. بأي لغة تقرأ؟",
"Always where you left off":"تكمل من حيث توقفت","Stop any film, any time. Merula remembers the second. Swipe to jump, hold for double speed.":"أوقف أي فيلم متى شئت، وميرولا تتذكر الثانية نفسها. اسحب للتنقل، واضغط مطوّلًا للسرعة المضاعفة.",
"Just you and your films":"أنت وأفلامك فقط","No ads, no account, no tracking. Your videos never leave your device.":"بلا إعلانات، بلا حساب، بلا تتبّع. وفيديوهاتك لا تغادر جهازك.",
"Look for subtitles online?":"نبحث عن الترجمة على الإنترنت؟","Look for Subtitles":"ابحث عن الترجمة","Not Now":"ليس الآن","Merula sends the title and a fingerprint of the file to OpenSubtitles and SubDL. Never the video itself.":"ترسل ميرولا العنوان وبصمة من الملف إلى OpenSubtitles وSubDL. ولا ترسل الفيديو نفسه أبدًا.",
"Sends the title and a fingerprint of the file to OpenSubtitles and SubDL. Never the video itself.":"نرسل العنوان وبصمة من الملف إلى OpenSubtitles وSubDL، ولا نرسل الفيديو نفسه أبدًا.","Skip":"تخطي","Continue":"متابعة","Get Started":"ابدأ","Watch a Short Film First":"شاهد فيلمًا قصيرًا أولًا","Watch a Short Film":"شاهد فيلمًا قصيرًا","Page %lld of %lld":"صفحة %lld من %lld",
"Ads":"إعلانات","Account":"حساب","Tracking":"تتبّع","First Song":"الأغنية الأولى","Website":"الموقع","Help and Contact":"المساعدة والتواصل","Privacy Policy":"سياسة الخصوصية","Show the Introduction Again":"اعرض المقدمة مجددًا",
}
PLURAL = {
"%lld episodes":({"one":"%lld episode","other":"%lld episodes"},{"zero":"لا حلقات","one":"حلقة واحدة","two":"حلقتان","few":"%lld حلقات","many":"%lld حلقة","other":"%lld حلقة"}),
"%lld seconds":({"one":"%lld second","other":"%lld seconds"},{"zero":"%lld ثانية","one":"ثانية واحدة","two":"ثانيتان","few":"%lld ثوانٍ","many":"%lld ثانية","other":"%lld ثانية"}),
"%lld minutes":({"one":"%lld minute","other":"%lld minutes"},{"zero":"%lld دقيقة","one":"دقيقة واحدة","two":"دقيقتان","few":"%lld دقائق","many":"%lld دقيقة","other":"%lld دقيقة"}),
"Back %lld seconds":({"one":"Back %lld second","other":"Back %lld seconds"},{"zero":"رجوع %lld ثانية","one":"رجوع ثانية","two":"رجوع ثانيتين","few":"رجوع %lld ثوانٍ","many":"رجوع %lld ثانية","other":"رجوع %lld ثانية"}),
"Forward %lld seconds":({"one":"Forward %lld second","other":"Forward %lld seconds"},{"zero":"تقديم %lld ثانية","one":"تقديم ثانية","two":"تقديم ثانيتين","few":"تقديم %lld ثوانٍ","many":"تقديم %lld ثانية","other":"تقديم %lld ثانية"}),
"Remove %lld titles?":({"one":"Remove %lld title?","other":"Remove %lld titles?"},{"zero":"إزالة %lld عنوان؟","one":"إزالة عنوان واحد؟","two":"إزالة عنوانين؟","few":"إزالة %lld عناوين؟","many":"إزالة %lld عنوانًا؟","other":"إزالة %lld عنوان؟"}),
}
unit=lambda v:{"stringUnit":{"state":"translated","value":v}}
strings={}
for k,v in AR.items():
    strings[k]={"localizations":{"ar":unit(v)}}
for k,(en,ar) in PLURAL.items(): strings[k]={"localizations":{"en":{"variations":{"plural":{q:unit(t) for q,t in en.items()}}},"ar":{"variations":{"plural":{q:unit(t) for q,t in ar.items()}}}}}
json.dump({"sourceLanguage":"en","strings":dict(sorted(strings.items())),"version":"1.0"},open("Sahra/Resources/Localizable.xcstrings","w"),ensure_ascii=False,indent=1)
info={"CFBundleDisplayName":("Merula","ميرولا"),"NSLocalNetworkUsageDescription":("Merula plays videos from addresses on your own network when you open one.","تشغّل ميرولا الفيديوهات من عناوين على شبكتك عندما تفتح واحدًا منها.")}
json.dump({"sourceLanguage":"en","strings":{k:{"localizations":{"en":unit(e),"ar":unit(a)}} for k,(e,a) in info.items()},"version":"1.0"},open("Sahra/Resources/InfoPlist.xcstrings","w"),ensure_ascii=False,indent=1)
print(len(strings),"strings")
# The other languages live in scripts/languages.
import subprocess; subprocess.run([sys.executable, "scripts/add_languages.py", "--write"], check=True)
