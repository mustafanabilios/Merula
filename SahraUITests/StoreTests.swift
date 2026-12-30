import XCTest

/// Takes the pictures for the App Store page: real screens on a library of films we drew ourselves. Not part of the normal checks.
/// `scripts/bench.sh` runs it with the step `store`.
final class StoreTests: XCTestCase {
    @MainActor private var app: XCUIApplication!

    override func setUp() async throws { continueAfterFailure = true }

    /// The same films under their Arabic names, so an Arabic library looks like one.
    private static let arabicNames = [
        "Caravan.2023.1080p.WEB-DL.H264": "القافلة 2023 1080p", "Low.Tide.2024.1080p.BluRay.x264-SAHRA": "البحر الهادئ 2024 1080p", "The Night Bus 2022 1080p": "حافلة الليل 2022 1080p",
        "True.North.2025.2160p.WEB-DL": "أقصى الشمال 2025 2160p", "Second.Orbit.2026.1080p.WEB-DL": "المدار الثاني 2026 1080p",
        "Harbour.Lights.S01E01.The.Keeper.1080p.WEB-DL": "أضواء الميناء S01E01 الحارس", "Harbour.Lights.S01E02.North.Face.1080p.WEB-DL": "أضواء الميناء S01E02 الضباب", "Harbour.Lights.S01E03.Slack.Water.1080p.WEB-DL": "أضواء الميناء S01E03 المدّ",
        "After Midnight": "بعد منتصف الليل"
    ]

    /// Languages after English and Arabic: what the two films on the pictures say, and the region that belongs to the language.
    private static let others: [String: (north: String, harbour: String, region: String)] = [
        "de": ("Von hier sieht man den ganzen Himmel.", "Lass das Licht für mich an.", "de_DE"),
        "fr": ("D’ici, on voit tout le ciel.", "Laisse la lumière allumée.", "fr_FR"),
        "es": ("Desde aquí se ve todo el cielo.", "Déjame la luz encendida.", "es_MX"),
        "pt-BR": ("Daqui dá para ver o céu inteiro.", "Deixa a luz acesa para mim.", "pt_BR"),
        "ru": ("Отсюда видно всё небо.", "Оставь для меня свет.", "ru_RU"),
        "ja": ("ここからは、空がぜんぶ見える。", "明かりをつけておいてね。", "ja_JP"),
        "ko": ("여기선 하늘이 다 보여.", "불을 켜 두고 기다려 줘.", "ko_KR"),
        "zh-Hans": ("从这里，能看见整片天空。", "为我留一盏灯。", "zh_CN")
    ]

    @MainActor private func films(_ language: String) throws -> URL {
        let source = try XCTUnwrap(Bundle(for: StoreTests.self).url(forResource: "Samples", withExtension: nil))
        let folder = FileManager.default.temporaryDirectory.appending(path: "Store-\(language)", directoryHint: .isDirectory)
        try? FileManager.default.removeItem(at: folder)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        for file in try FileManager.default.contentsOfDirectory(at: source, includingPropertiesForKeys: nil) where !file.lastPathComponent.hasPrefix("IMG_") {
            var name = file.lastPathComponent
            if let line = Self.others[language] {
                if name.hasPrefix("قهوة") { continue }
                // The films keep their English names, as they do on most phones; only the subtitles change.
                guard name.hasSuffix(".srt") else { try FileManager.default.copyItem(at: file, to: folder.appending(path: name)); continue }
                guard name.hasSuffix(".en.srt"), name.hasPrefix("True.North") || name.hasPrefix("Harbour.Lights") else { continue }
                let isNorth = name.hasPrefix("True.North")
                let text = try String(contentsOf: file, encoding: .utf8)
                    .replacingOccurrences(of: isNorth ? "You can see the whole sky from here." : "Leave the light on for me.", with: isNorth ? line.north : line.harbour)
                name = name.replacingOccurrences(of: ".en.srt", with: ".\(language.prefix(2)).srt")
                try text.write(to: folder.appending(path: name), atomically: true, encoding: .utf8)
                continue
            }
            // Only the language on the picture may come on by itself.
            if name.hasSuffix(".srt"), !name.hasSuffix(".\(language).srt") { continue }
            if language == "ar", let pair = Self.arabicNames.first(where: { name.hasPrefix($0.key) }) { name = pair.value + name.dropFirst(pair.key.count) }
            try FileManager.default.copyItem(at: file, to: folder.appending(path: name))
        }
        return folder
    }

    /// Opens the app the way a picture needs it: the film, the place and the light come as arguments, so nothing has to be found and tapped first.
    @MainActor private func launch(_ language: String, dark: Bool = true, wide: Bool = false, until id: String, extra: [String] = []) throws {
        app = XCUIApplication()
        app.launchArguments = ["-SahraTemporaryLibrary", "-SahraSamples", try films(language).path, "-AppleLanguages", "(\(language))", "-AppleLocale", Self.others[language]?.region ?? (language == "ar" ? "ar" : "en_US"),
                               "-SahraStore", "-SahraAppearance", dark ? "dark" : "light"] + extra
        app.launch()
        XCUIDevice.shared.orientation = wide ? .landscapeLeft : .portrait
        isWide = wide
        XCTAssertTrue(app.buttons[id].firstMatch.waitForExistence(timeout: 120), id)
        sleep(Self.pause)
    }

    /// Long enough for a film to start and for the controls to go away again.
    #if arch(x86_64)
    private static let pause: UInt32 = 26
    #else
    private static let pause: UInt32 = 12
    #endif

    private var device: String {
        let name = ProcessInfo.processInfo.environment["SIMULATOR_DEVICE_NAME"] ?? ""
        return name.contains("iPad") ? "ipad" : name.contains("Duo") ? "duo" : "iphone"
    }
    @MainActor private var isWide = false

    @MainActor private func snap(_ name: String, _ language: String) {
        let picture = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        picture.name = "store-\(device)-\(language)-\(name)" + (isWide ? "-wide" : "")
        picture.lifetime = .keepAlways
        add(picture)
    }

    @MainActor private func walk(_ language: String) throws {
        let isArabic = language == "ar", play = "player.playPause"
        let north = isArabic ? "أقصى الشمال" : "True.North", harbour = isArabic ? "أضواء الميناء S01E02" : "Harbour.Lights.S01E02"
        try launch(language, until: "resume")
        snap("home", language)
        for (name, film) in [("film", north), ("film-2", isArabic ? "القافلة" : "Caravan"), ("film-3", harbour)] {
            try launch(language, wide: true, until: play, extra: ["-SahraOpen", film])
            snap(name, language)
        }
        try launch(language, wide: true, until: play, extra: ["-SahraOpen", north, "-SahraKeepsControls"])
        snap("controls", language)
        app.buttons["player.subtitles"].firstMatch.tap()
        _ = app.buttons["panel.close"].firstMatch.waitForExistence(timeout: 30)
        sleep(2)
        snap("subtitles", language)
        try launch(language, until: play, extra: ["-SahraOpen", north, "-SahraKeepsControls"])
        snap("upright", language)
        try launch(language, dark: false, until: "resume")
        snap("home-light", language)
        try launch(language, dark: false, until: "add", extra: ["-SahraPlace", "library"])
        snap("library", language)
        try launch(language, dark: false, until: "listening.playPause", extra: ["-SahraOpen", isArabic ? "بعد منتصف الليل" : "After Midnight"])
        snap("listening", language)
        // Half open on a table. Phones that cannot fold only pretend, to look at the arrangement.
        try launch(language, until: play, extra: ["-SahraOpen", north, "-SahraFold", "table"])
        snap("table", language)
        app.terminate()
    }

    /// The first start on a new Simulator can take minutes, and whichever walk comes first would pay for it. Tests run in the order of their names.
    @MainActor func testABeginning() throws {
        app = XCUIApplication()
        app.launchArguments = ["-SahraTemporaryLibrary", "-SahraSamples", try films("en").path, "-SahraStore"]
        app.launch()
        sleep(75)
        app.terminate()
    }

    /// The language the workbench asks for: TEST_RUNNER_LANGUAGES=de.
    private var asked: String { ProcessInfo.processInfo.environment["LANGUAGES"] ?? "de" }

    /// One picture for the App Store page. Asks the app nothing, because one unanswered question on a slow machine would cost all of them: it only opens, waits and looks. Each picture is a test of its own for the same reason.
    @MainActor private func picture(_ name: String, dark: Bool = true, wide: Bool = false, _ extra: [String] = []) throws {
        let language = asked
        app = XCUIApplication()
        app.launchArguments = ["-SahraTemporaryLibrary", "-SahraSamples", try films(language).path, "-AppleLanguages", "(\(language))", "-AppleLocale", Self.others[language]?.region ?? "en_US",
                               "-SahraStore", "-SahraAppearance", dark ? "dark" : "light"] + extra
        app.launch()
        XCUIDevice.shared.orientation = wide ? .landscapeLeft : .portrait
        isWide = wide
        // Some of these machines need a minute until the film is there.
        for _ in 0..<24 where !isFilled() { sleep(6) }
        sleep(Self.pause / 2 + 4)
        for _ in 0..<10 where !isFilled() { sleep(6) }
        snap(name, language)
    }

    @MainActor func testPicture1() throws { try picture("home") }
    @MainActor func testPicture2() throws { try picture("library", dark: false, ["-SahraPlace", "library"]) }
    @MainActor func testPicture3() throws { try picture("listening", dark: false, ["-SahraOpen", "After Midnight"]) }
    @MainActor func testPicture4() throws { try picture("controls", wide: true, ["-SahraOpen", "True.North", "-SahraKeepsControls"]) }
    @MainActor func testPicture5() throws { try picture("film", wide: true, ["-SahraOpen", "True.North"]) }
    @MainActor func testPicture6() throws { try picture("film-3", wide: true, ["-SahraOpen", "Harbour.Lights.S01E02"]) }

    /// Whether there is something to see, and not one colour with a sign in the middle.
    @MainActor private func isFilled() -> Bool {
        let side = 40
        var pixels = [UInt8](repeating: 0, count: side * side * 4)
        guard let picture = XCUIScreen.main.screenshot().image.cgImage,
              let context = CGContext(data: &pixels, width: side, height: side, bitsPerComponent: 8, bytesPerRow: side * 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return true }
        context.draw(picture, in: CGRect(x: 0, y: 0, width: side, height: side))
        var counts: [Int: Int] = [:]
        for index in stride(from: 0, to: pixels.count, by: 4) { counts[Int(pixels[index] >> 5) << 6 | Int(pixels[index + 1] >> 5) << 3 | Int(pixels[index + 2] >> 5), default: 0] += 1 }
        return (counts.values.max() ?? 0) < side * side * 80 / 100
    }

    /// Where long words show themselves: the introduction and a panel of the player.
    @MainActor func testWords() throws {
        let language = asked
        app = XCUIApplication()
        app.launchArguments = ["-SahraTemporaryLibrary", "-SahraIntroduction", "-AppleLanguages", "(\(language))", "-AppleLocale", Self.others[language]?.region ?? "en_US", "-SahraAppearance", "light"]
        app.launch()
        XCUIDevice.shared.orientation = .portrait
        isWide = false
        let next = app.buttons["welcome.next"].firstMatch
        XCTAssertTrue(next.waitForExistence(timeout: 120))
        for page in 1...4 {
            sleep(3)
            snap("welcome-\(page)", language)
            if page < 4 { next.tap() }
        }
        app.terminate()
        try launch(language, until: "player.playPause", extra: ["-SahraOpen", "True.North", "-SahraKeepsControls"])
        app.buttons["player.subtitles"].firstMatch.tap()
        _ = app.buttons["panel.close"].firstMatch.waitForExistence(timeout: 30)
        sleep(2)
        snap("panel", language)
    }

    @MainActor func testArabic() throws { try walk("ar") }
    @MainActor func testEnglish() throws { try walk("en") }

    /// The opening scene and the introduction, page by page.
    @MainActor func testIntroduction() throws {
        for (language, dark) in [("en", false), ("ar", true)] {
            app = XCUIApplication()
            app.launchArguments = ["-SahraTemporaryLibrary", "-SahraIntroduction", "-AppleLanguages", "(\(language))", "-AppleLocale", language == "ar" ? "ar" : "en_US", "-SahraAppearance", dark ? "dark" : "light"]
            app.launch()
            XCUIDevice.shared.orientation = .portrait
            for frame in 0..<6 { snap("splash-\(frame)", language) }
            let next = app.buttons["welcome.next"].firstMatch
            XCTAssertTrue(next.waitForExistence(timeout: 20))
            for page in 1...4 {
                sleep(3)
                snap("welcome-\(page)", language)
                if page < 4 { next.tap() }
            }
            app.buttons["welcome.sample"].firstMatch.tap()
            XCTAssertTrue(app.buttons["player.playPause"].firstMatch.waitForExistence(timeout: 30), "The short film opens")
            sleep(7)
            snap("sample", language)
            app.terminate()
        }
    }
}
