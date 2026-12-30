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

    @MainActor private func films(_ language: String) throws -> URL {
        let source = try XCTUnwrap(Bundle(for: StoreTests.self).url(forResource: "Samples", withExtension: nil))
        let folder = FileManager.default.temporaryDirectory.appending(path: "Store-\(language)", directoryHint: .isDirectory)
        try? FileManager.default.removeItem(at: folder)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        for file in try FileManager.default.contentsOfDirectory(at: source, includingPropertiesForKeys: nil) where !file.lastPathComponent.hasPrefix("IMG_") {
            var name = file.lastPathComponent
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
        app.launchArguments = ["-SahraTemporaryLibrary", "-SahraSamples", try films(language).path, "-AppleLanguages", "(\(language))", "-AppleLocale", language == "ar" ? "ar" : "en_US",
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
