#!/usr/bin/env python3
"""Turns a checkout of mustafanabilios/Barq into the vendored half of Packages/BarqKit.

Called by scripts/sync_barq.sh:  port.py <barq checkout> <commit> <commit date>

It always starts from Barq's untouched files, builds the result in a temporary folder and only swaps it in when every step worked,
so running it twice gives the same files. When Barq changes a line that Merula adapts, it stops and names the line; Merula's copy
stays as it was. Barq lives in a module of its own, so names never clash with Merula's.

What other phones depend on (WireProtocol.swift, ports, the Bonjour type, the code for Android) is never touched.
"""
import json
import pathlib
import re
import shutil
import sys
import tempfile

BARQ = pathlib.Path(sys.argv[1]).resolve()
COMMIT, DATE = sys.argv[2], sys.argv[3]
REPO = pathlib.Path(__file__).resolve().parents[2]
KIT = REPO / "Packages/BarqKit/Sources/BarqKit"
DEST = KIT / "Vendor"
CATALOGUE = REPO / "Sahra/Resources/Localizable.xcstrings"
LANGUAGES = ["ar", "de", "fr", "es", "pt-BR", "ja", "ko", "zh-Hans", "ru"]

PARTS = ("Core", "Engine", "Move", "Web", "UI")
APP_FILES = {"SendSelection.swift", "BarqApp.swift", "Demo.swift", "AutoTest.swift"}

# Merula has its own introduction and its own What's New, and Barq doesn't ask for ratings here. A file in `replacements` takes the
# place of Barq's file of the same name, and keeps the names that the rest of Barq mentions. Texts of the replaced file stay behind.
REPLACEMENTS = pathlib.Path(__file__).resolve().parent / "replacements"

# What Barq does when it starts. BarqHost does the same when somebody opens Barq inside Merula, so a new line here needs a look
# at BarqHost.start. The one that has to run while the app launches goes into BarqLaunch.swift; Barq 1.4 no longer has it.
AT_LAUNCH = ["FileStore.cleanCaches()", "AndroidLink.forgetOldNetworks()", "DotPipeline.prepare()"]
REGISTER = "BackgroundActivity.registerHandlers()"

# Never different from Barq's own file.
PROTOCOL = ("Core/WireProtocol.swift", "Core/NetworkKit.swift", "Engine/SendSession.swift", "Engine/ReceiveSession.swift",
            "Engine/PeerService.swift", "Engine/AndroidLink.swift", "Web/HTTP.swift", "Move/MoveSender.swift", "Move/MovePlan.swift")

problems = []


def read(path):
    return path.read_text(encoding="utf-8")


def replaced():
    """Barq's files that Merula has its own version of, as far as this Barq has them."""
    names = [str(file.relative_to(REPLACEMENTS)) for file in sorted(REPLACEMENTS.rglob("*.swift"))]
    return [name for name in names if (BARQ / "Barq" / name).exists()]


def swap(root, name, old, new, why, count=1, optional=False):
    """Replaces one exact piece of a Barq file; complains if Barq no longer has it."""
    path = root / name
    text = read(path) if path.exists() else ""
    if optional and old not in text:
        return
    if text.count(old) != count:
        problems.append(f"{name}: {why}\n    looked for: {old.strip().splitlines()[0]}")
        return
    path.write_text(text.replace(old, new), encoding="utf-8")


def link(root, name, which, ours):
    """Points one of Barq's links at Merula's own page, whatever address Barq has there: received films and permissions are Merula's."""
    path = root / name
    text, found = re.subn(rf"static let {which} = URL\(.*\)!", f"static let {which} = {ours}", read(path))
    if found != 1:
        problems.append(f"{name}: the {which} link\n    looked for: static let {which} = URL(string:")
        return
    path.write_text(text, encoding="utf-8")


def cut_block(root, name, start, why):
    """Removes a top-level declaration, from the line `start` to its closing brace."""
    path = root / name
    text = read(path)
    at = text.find(start)
    if at < 0:
        problems.append(f"{name}: {why}\n    looked for: {start}")
        return
    depth, i = 0, text.index("{", at)
    while True:
        depth += {"{": 1, "}": -1}.get(text[i], 0)
        i += 1
        if depth == 0:
            break
    path.write_text(text[:at].rstrip("\n") + "\n\n" + text[i:].lstrip("\n"), encoding="utf-8")


def copy(root):
    for part in PARTS:
        (root / part).mkdir(parents=True)
        for file in sorted((BARQ / "Barq" / part).glob("*.swift")):
            shutil.copyfile(file, root / part / file.name)
    (root / "App").mkdir()
    for file in sorted((BARQ / "Barq/App").glob("*.swift")):
        if file.name in APP_FILES:
            shutil.copyfile(file, root / "App" / file.name)
        else:
            problems.append(f"App/{file.name}: new file in Barq/App. Decide whether Merula needs it (APP_FILES).")
    for folder in sorted(p.name for p in (BARQ / "Barq").iterdir() if p.is_dir()):
        if folder not in PARTS + ("App", "Resources"):
            problems.append(f"{folder}: new folder in Barq. Add it to PARTS.")
    for name in replaced():
        shutil.copyfile(REPLACEMENTS / name, root / name)
    (root / "Resources").mkdir()
    shutil.copyfile(BARQ / "Barq/Resources/index.html", root / "Resources/index.html")


def adapt(root):
    app, settings, store, theme, home = "App/BarqApp.swift", "Core/AppSettings.swift", "Core/FileStore.swift", "UI/Theme.swift", "UI/HomeView.swift"

    # 1. Merula is the app: Barq brings only its screens.
    launch = re.search(r"didFinishLaunchingWithOptions[^{]*\{\n(.*?)\n\s*return true", read(root / app), re.S)
    lines = [line.strip() for line in launch[1].splitlines()] if launch else []
    if [line for line in lines if line != REGISTER] != AT_LAUNCH:
        problems.append(f"{app}: Barq does something else when it starts. Look at BarqHost.start, then update AT_LAUNCH.")
    (root / "BarqLaunch.swift").write_text(
        "/// What Barq needs before the app has finished launching. Written by scripts/sync_barq.sh.\n"
        f"enum BarqLaunch {{\n    static func run() {{{f' {REGISTER} ' if REGISTER in lines else ''}}}\n}}\n", encoding="utf-8")
    cut_block(root, app, "@main\nstruct BarqApp: App", "the @main app to remove")
    cut_block(root, app, "final class AppDelegate", "the app delegate to remove")
    swap(root, app, "    @StateObject private var flow = Flow()\n", "    @ObservedObject var flow: Flow\n", "the root screen's own Flow (Merula passes one in)")
    swap(root, app, "        .onOpenURL(perform: open)\n", "", "opening files from other apps (Merula's own job)")
    swap(root, app, "        return true\n    }\n\n    private func open(_ url: URL) {", "        return BarqHost.shared.playsSplash\n    }\n\n    private func open(_ url: URL) {",
         "when the lightning is shown")
    link(root, app, "help", "MerulaPages.support")
    link(root, app, "privacy", "MerulaPages.privacy")
    swap(root, settings, "sawIntro = defaults.bool(forKey: Key.sawIntro)", "sawIntro = true // Merula's own page comes first", "whether Barq's first pages were seen")

    # 2. Settings keys and the history file get names of their own.
    for key in ("deviceName", "deviceID", "saveMediaToPhotos", "onboarded", "sawIntro", "seenVersion"):
        swap(root, settings, f'= "{key}"', f'= "barq.{key}"', f"the settings key {key}")
    swap(root, "Engine/TransferCenter.swift", '"history.json"', '"barq-history.json"', "the history file")

    # 3. Films stay in Merula, pictures go to Photos. Merula hears about every file that has found its place.
    swap(root, store, "let media = groups.filter { $0.allSatisfy { FileKind.of(name: $0.name).isMedia } }",
         "let media = groups.filter(BarqHost.belongsInPhotos)", "what goes to Photos")
    swap(root, store, "var rest = groups.filter { !$0.allSatisfy { FileKind.of(name: $0.name).isMedia } }.flatMap { $0 }",
         "var rest = groups.filter { !BarqHost.belongsInPhotos($0) }.flatMap { $0 }", "what stays with the files")
    swap(root, store, "if (try? fm.copyItem(at: item.url, to: dest)) != nil { result.files += 1 } else { result.failed = item.name }\n            }\n",
         "if (try? fm.copyItem(at: item.url, to: dest)) != nil { result.files += 1 } else { result.failed = item.name }\n            }\n"
         "            BarqHost.arrived(dest)\n", "the end of saving a file")

    # 4. Documents/Inbox belongs to Merula, and its folder shouldn't get an empty Received folder.
    swap(root, store, """        // Files opened into the app from other apps land in Documents/Inbox.
        try? fm.removeItem(at: documents.appendingPathComponent("Inbox", isDirectory: true))
""", "        // Documents/Inbox is Merula's: films opened from other apps wait there.\n", "the Inbox cleanup")
    swap(root, store, "for dir in [receivedFolder, incomingRoot, outgoingRoot]", "for dir in [incomingRoot, outgoingRoot]", "the folders made at the start")

    # 5. Films are sent from where they are. Barq gets a link to them, and a link has the size of its film.
    swap(root, "Core/Models.swift", "attributesOfItem(atPath: url.path)", "attributesOfItem(atPath: url.resolvingSymlinksInPath().path)", "the size of a file to send")
    swap(root, "UI/Poster.swift", "    private static func make(url: URL, name: String) async -> Poster {\n",
         "    private static func make(url: URL, name: String) async -> Poster {\n"
         "        if let picture = BarqHost.picture(of: url) { return Poster(image: cover(picture)) }\n", "the picture that travels")

    # 6. Nothing of Barq runs while it is closed.
    swap(root, "Engine/BackgroundActivity.swift", """    private let monitor = NWPathMonitor(requiredInterfaceType: .wifi)

    private init() {
        monitor.pathUpdateHandler""", """    private var monitor: NWPathMonitor?

    private init() { start() }

    func stop() {
        monitor?.cancel()
        monitor = nil
    }

    func start() {
        guard monitor == nil else { return }
        let monitor = NWPathMonitor(requiredInterfaceType: .wifi)
        self.monitor = monitor
        monitor.pathUpdateHandler""", "the Wi-Fi monitor")

    # 7. The page for browsers is in this module's bundle.
    swap(root, "Web/WebServer.swift", 'Bundle.main.url(forResource: "index", withExtension: "html")', 'Bundle.module.url(forResource: "index", withExtension: "html")', "the page for browsers")

    # 8. A way back to Merula, and the first page again.
    swap(root, home, '                RoundButton(symbol: "clock", label: "History") { sheet = .history }\n',
         '                RoundButton(symbol: "xmark", label: "Close") { BarqHost.shared.close() }\n'
         '                RoundButton(symbol: "clock", label: "History") { sheet = .history }\n', "the left of the home header")
    swap(root, home, '                RoundButton(symbol: "gearshape", label: "Settings") { sheet = .settings }\n',
         '                RoundButton(symbol: "questionmark", label: "Help") { BarqHost.shared.showsIntroAgain = true }\n'
         '                RoundButton(symbol: "gearshape", label: "Settings") { sheet = .settings }\n', "the right of the home header")
    swap(root, home, '                    Button("What’s New") { news = true }\n', "", "Barq's own What's New")
    swap(root, home, 'LabeledContent("Version", value: Self.version)', 'LabeledContent("Version", value: BarqVersion.text)', "the version in Barq's settings")
    swap(root, home, """                Section {
                    Link("Rate Barq", destination: AppLinks.review)
                } footer: {
                    Text("They got big by being loud. We grow with you, and with your rating.")
                }
""", "", "Barq's own rating (since 1.4)", optional=True)
    # Films from the library come first, photos and files share the row below.
    swap(root, "UI/SendViews.swift", """                VStack(spacing: 16) {
                    BigTile(title: "Photos", symbol: "photo.on.rectangle.angled", filled: true) {
                        Pickers.shared.photos { selection.add(media: $0, then: onReady) }
                    }
                    BigTile(title: "Files", symbol: "folder") {
                        Pickers.shared.files { selection.add(documents: $0, then: onReady) }
                    }
                }
""", """                VStack(spacing: 16) {
                    BigTile(title: "My Films", symbol: "film.stack", filled: true) {
                        BarqHost.shared.pickFilms { selection.restore($0); onReady() }
                    }
                    HStack(spacing: 16) {
                        BigTile(title: "Photos", symbol: "photo.on.rectangle.angled") {
                            Pickers.shared.photos { selection.add(media: $0, then: onReady) }
                        }
                        BigTile(title: "Files", symbol: "folder") {
                            Pickers.shared.files { selection.add(documents: $0, then: onReady) }
                        }
                    }
                }
""", "the choice of what to send")
    # After receiving a film, the one thing to do is to watch it.
    swap(root, "UI/TransferView.swift", 'BigButton(title: "See the files", symbol: "folder", filled: false) { openReceivedFolder() }', "ArrivedButton()", "the button for received files")
    swap(root, "UI/TransferView.swift", '\n            BigButton(title: "OK") {\n', '\n            BigButton(title: "OK", filled: !(transfer.direction == .received && transfer.savedToFiles > 0 && BarqHost.shared.hasFilms)) {\n',
         "the button after a transfer")

    # 9. On wide screens the two big buttons stand side by side, and the camera's picture turns with the screen.
    swap(root, home, '''            BigTile(title: "Send", symbol: "arrow.up", filled: true) { flow.go(.sendWhat) }
            BigTile(title: "Receive", symbol: "arrow.down") { flow.go(.receive) }
''', '''            BarqTiles {
                BigTile(title: "Send", symbol: "arrow.up", filled: true) { flow.go(.sendWhat) }
                BigTile(title: "Receive", symbol: "arrow.down") { flow.go(.receive) }
            }
''', "the two big buttons")
    swap(root, "UI/CodeScanner.swift", "        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }\n",
         "        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }\n\n"
         "        override func layoutSubviews() {\n            super.layoutSubviews()\n            BarqHost.turnCamera(self)\n        }\n",
         "the camera's picture")
    # Barq is itself something shown over Merula, so "nothing covers the app" has to mean "no picker does".
    swap(root, "UI/Pickers.swift", """            let covered = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\\.windows)
                .contains { $0.rootViewController?.presentedViewController != nil }
            if !covered { return }
""", "            if !BarqHost.isPickerOpen { return }\n", "waiting until a picker has gone")

    # 10. Merula's colours: ink and ivory instead of black and white, and amber for the one thing to do next.
    look = "BarqLook.current"
    swap(root, theme, "static let page = Color(uiColor: .systemBackground)", f"static var page: Color {{ {look}.page }}", "the colour of the page")
    swap(root, theme, "static let card = Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(white: 0.12, alpha: 1) : UIColor(white: 0.95, alpha: 1) })",
         f"static var card: Color {{ {look}.card }}", "the colour of cards")
    swap(root, theme, "static let line = Color(uiColor: .separator)", f"static var line: Color {{ {look}.line }}", "the colour of lines")
    swap(root, theme, "static let ink = Color.primary", f"static var ink: Color {{ {look}.ink }}", "the ink")
    swap(root, theme, "static let muted = Color.secondary", f"static var muted: Color {{ {look}.muted }}", "the quiet ink")
    swap(root, theme, "static let inverse = Color(uiColor: .systemBackground)", f"static var inverse: Color {{ {look}.page }}", "text on ink")
    swap(root, theme, "filled ? Theme.inverse : Theme.ink", f"filled ? {look}.onSpark : Theme.ink", "the text of filled buttons", count=2)
    swap(root, theme, "if filled { shape.fill(Theme.ink) }", f"if filled {{ shape.fill({look}.spark) }}", "filled buttons", count=2)
    swap(root, theme, ".stroke(Theme.ink, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))", f".stroke({look}.spark, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))",
         "the ring that fills")
    swap(root, "UI/TransferMotion.swift", "canvas.fill(path, with: .color(Theme.ink))", f"canvas.fill(path, with: .color({look}.spark))", "the bolt between the phones")
    swap(root, "UI/TransferMotion.swift", ".stroke(Theme.ink, lineWidth: 1.6)", f".stroke({look}.spark, lineWidth: 1.6)", "the ring at the end")
    swap(root, "UI/DotStage.swift", "        let page: Double = scene.dark ? 0 : 1\n        let ink = Float(1 - page)\n",
         f"        let (page, ink) = {look}.stage(dark: scene.dark)\n", "the colours of the dots")
    swap(root, "UI/DotStage.swift", "frame.ink = SIMD4(ink, ink, ink, 1)", "frame.ink = ink", "the ink of the dots")
    swap(root, "UI/DotStage.swift", "MTLClearColor(red: page, green: page, blue: page, alpha: 1)",
         "MTLClearColor(red: Double(page.x), green: Double(page.y), blue: Double(page.z), alpha: 1)", "the page behind the dots")
    splash = root / "UI/SplashView.swift"
    text, night = re.subn(r"\.color\(\.black\)", f".color({look}.night)", read(splash))
    text, light = re.subn(r"\.color\(\.white\b", f".color({look}.spark", text)
    if not night or not light or ".color(." in text:
        problems.append("UI/SplashView.swift: the colours of the lightning")
    splash.write_text(text, encoding="utf-8")


def version(root):
    number = re.search(r'MARKETING_VERSION: "([^"]+)"', read(BARQ / "project.yml"))
    if not number:
        problems.append("project.yml: Barq's version number")
        return
    (root / "BarqVersion.swift").write_text(
        "/// Which Barq this is. Written by scripts/sync_barq.sh.\n"
        f'enum BarqVersion {{\n    static let text = "{number[1]} ({COMMIT[:7]})"\n}}\n', encoding="utf-8")


STRING = re.compile(r'^"((?:[^"\\]|\\.)*)"\s*=\s*"((?:[^"\\]|\\.)*)";', re.M)
MARK = "Barq"


def texts(root):
    """Barq's texts go into Merula's catalogue, marked, so that the next sync can take them out again. Merula's own wording wins."""
    tables = {lang: dict(STRING.findall(read(BARQ / f"Barq/Resources/{lang}.lproj/Localizable.strings"))) for lang in LANGUAGES}
    plain = lambda s: json.loads('"' + s.replace("\n", "\\n") + '"')
    kept = "".join(read(file) for file in sorted(root.rglob("*.swift")))
    skipped = "".join(read(BARQ / "Barq" / name) for name in replaced())
    catalogue = json.loads(read(CATALOGUE))
    strings = {key: value for key, value in catalogue["strings"].items() if value.get("comment") != MARK}
    added = 0
    for key in sorted(set().union(*tables.values())):
        # Texts that only a replaced file shows stay behind with it.
        if f'"{key}"' in skipped and f'"{key}"' not in kept:
            continue
        name = plain(key)
        if name in strings:
            continue
        missing = [lang for lang in LANGUAGES if key not in tables[lang]]
        if missing:
            problems.append(f"no translation for {key!r} in {', '.join(missing)}")
        strings[name] = {"comment": MARK, "extractionState": "manual",
                         "localizations": {lang: {"stringUnit": {"state": "translated", "value": plain(tables[lang].get(key, key))}} for lang in LANGUAGES}}
        added += 1
    catalogue["strings"] = strings
    return json.dumps(catalogue, ensure_ascii=False, indent=1), added


NOTE = """# Barq inside Merula

These files come from https://github.com/mustafanabilios/Barq and are written by `scripts/sync_barq.sh`. Don't edit them here: the next
sync replaces the whole folder. Merula's own side of it is in `Host` next to this folder, and in `Sahra/Barq`.

- Commit: `{commit}`
- Commit date: {date}

To bring in a newer Barq: `scripts/sync_barq.sh` (or `scripts/sync_barq.sh <branch, tag or commit>`), then the workflow `Barq in Merula`.
What the sync changes in Barq's files, and why, is written next to each change in `scripts/barq/port.py`.

Unchanged on purpose, so that Merula talks to Barq on iPhone and Android and to Tanzeel: `_barq._tcp`, the protocol version, port 47810,
`WireProtocol.swift` and the `barq://l?…` code.
"""


def check(root):
    for name in PROTOCOL:
        if read(root / name) != read(BARQ / "Barq" / name):
            problems.append(f"{name}: differs from Barq. Other phones depend on it.")
    for file in sorted(root.rglob("*.swift")):
        text = read(file)
        if "@main" in text:
            problems.append(f"{file.name}: still has @main")
        if '"Inbox"' in text:
            problems.append(f"{file.name}: touches Documents/Inbox, which is Merula's")
        for use in re.findall(r"Bundle\.main\.(?:url|path)\([^)]*\)", text):
            problems.append(f"{file.name}: looks for a file in the app's bundle: {use}")


def main():
    with tempfile.TemporaryDirectory() as tmp:
        root = pathlib.Path(tmp) / "Vendor"
        root.mkdir()
        copy(root)
        adapt(root)
        version(root)
        catalogue, added = texts(root)
        check(root)
        if problems:
            print("\nBarq changed in a way this script doesn't know yet. Nothing in Merula was changed.\n")
            for problem in problems:
                print("  ✗ " + problem)
            sys.exit(1)
        (root / "VENDORED.md").write_text(NOTE.format(commit=COMMIT, date=DATE), encoding="utf-8")
        if DEST.exists():
            shutil.rmtree(DEST)
        shutil.copytree(root, DEST)
        CATALOGUE.write_text(catalogue, encoding="utf-8")
    print(f"Barq {COMMIT[:7]} ({DATE}) is in Packages/BarqKit, with {added} texts.")


main()
