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

    @MainActor private func launch(_ language: String, dark: Bool, extra: [String] = []) throws {
        app = XCUIApplication()
        app.launchArguments = ["-SahraTemporaryLibrary", "-SahraSamples", try films(language).path, "-AppleLanguages", "(\(language))", "-AppleLocale", language == "ar" ? "ar" : "en_US",
                               "-SahraStore", "-SahraAppearance", dark ? "dark" : "light"] + extra
        app.launch()
        XCUIDevice.shared.orientation = .portrait
        isWide = false
        XCTAssertTrue(app.buttons["resume"].firstMatch.waitForExistence(timeout: 120))
        sleep(5)
    }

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

    @MainActor private func calm() {
        // Controls go away by themselves.
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: app.buttons["player.playPause"].firstMatch)
        _ = XCTWaiter.wait(for: [gone], timeout: 12)
        sleep(1)
    }

    @MainActor private func reveal() {
        let play = app.buttons["player.playPause"].firstMatch
        if !play.exists { app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.25)).tap() }
        _ = play.waitForExistence(timeout: 5)
        usleep(400_000)
    }

    /// Controls hide by themselves, so a button may have to be called back first.
    @MainActor private func press(_ id: String) {
        let button = app.buttons[id].firstMatch
        for _ in 0..<4 {
            if button.exists, button.isHittable { return button.tap() }
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.25)).tap()
            _ = button.waitForExistence(timeout: 4)
        }
        button.tap()
    }

    /// The Simulator turns iPhone Duo only by hand, so there the player's own button does it.
    @MainActor private func turn(wide: Bool) {
        if device == "duo" { press("player.rotate") } else { XCUIDevice.shared.orientation = wide ? .landscapeLeft : .portrait }
        isWide = wide
        sleep(3)
    }

    @MainActor private func openFilm(_ title: String) {
        let film = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "item." + title)).firstMatch
        for _ in 0..<4 where !film.isHittable { app.swipeUp() }
        film.tap()
        _ = app.buttons["player.playPause"].firstMatch.waitForExistence(timeout: 30)
        sleep(8)
    }

    @MainActor private func walk(_ language: String) throws {
        let isArabic = language == "ar"
        try launch(language, dark: true)
        snap("home", language)
        app.buttons["resume"].firstMatch.tap()
        XCTAssertTrue(app.buttons["player.playPause"].firstMatch.waitForExistence(timeout: 30))
        sleep(8)
        turn(wide: true)
        calm()
        snap("film", language)
        reveal()
        snap("controls", language)
        press("player.subtitles")
        _ = app.buttons["panel.close"].firstMatch.waitForExistence(timeout: 10)
        sleep(1)
        snap("subtitles", language)
        app.buttons["panel.close"].firstMatch.tap()
        turn(wide: false)
        calm()
        reveal()
        snap("upright", language)
        press("player.close")
        sleep(2)
        let others = isArabic ? ["القافلة", "أضواء الميناء S01E02"] : ["Caravan", "Harbour.Lights.S01E02"]
        for index in others.indices {
            openFilm(others[index])
            turn(wide: true)
            calm()
            snap("film-\(index + 2)", language)
            turn(wide: false)
            press("player.close")
            sleep(2)
        }
        app.terminate()

        try launch(language, dark: false)
        snap("home-light", language)
        let library = app.tabBars.buttons[isArabic ? "المكتبة" : "Library"].firstMatch
        (library.exists ? library : app.buttons[isArabic ? "المكتبة" : "Library"].firstMatch).tap()
        sleep(3)
        snap("library", language)
        let song = app.buttons["item.\(isArabic ? "بعد منتصف الليل" : "After Midnight").mp3"].firstMatch
        for _ in 0..<4 where !song.isHittable { app.swipeUp() }
        song.tap()
        if app.buttons["listening.playPause"].firstMatch.waitForExistence(timeout: 15) {
            sleep(4)
            snap("listening", language)
        }
        app.terminate()

        // Half open on a table. Phones that cannot fold only pretend, to look at the arrangement.
        try launch(language, dark: true, extra: ["-SahraFold", "table"])
        app.buttons["resume"].firstMatch.tap()
        _ = app.buttons["player.playPause"].firstMatch.waitForExistence(timeout: 30)
        sleep(5)
        snap("table", language)
        app.terminate()
    }

    @MainActor func testEnglish() throws { try walk("en") }
    @MainActor func testArabic() throws { try walk("ar") }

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
