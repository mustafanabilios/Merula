import XCTest

/// Walks through the app like a person would, on a library of sample films, and keeps a picture of every screen.
final class TourTests: XCTestCase {
    @MainActor private var app: XCUIApplication!

    override func setUp() async throws { continueAfterFailure = true }

    @MainActor private func launch(language: String = "en", dark: Bool = true, extra: [String] = []) throws {
        let samples = try XCTUnwrap(Bundle(for: TourTests.self).url(forResource: "Samples", withExtension: nil))
        app = XCUIApplication()
        app.launchArguments = ["-SahraTemporaryLibrary", "-SahraSamples", samples.path, "-AppleLanguages", "(\(language))",
                               "-AppleLocale", language == "ar" ? "ar" : "en_US",
                               "-SahraKeepsControls", "-SahraAppearance", dark ? "dark" : "light"] + extra
        app.launch()
        // Has no effect without an app on screen.
        XCUIDevice.shared.orientation = .portrait
    }

    @MainActor private func snap(_ name: String) {
        let picture = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        // The Simulator keeps pictures upright; the script that collects them turns the marked ones.
        picture.name = name + (XCUIDevice.shared.orientation.isLandscape ? "-wide" : "")
        picture.lifetime = .keepAlways
        add(picture)
    }

    @MainActor private var device: String { UIDevice.current.userInterfaceIdiom == .pad ? "ipad" : "iphone" }

    @MainActor func testFirstVisit() throws {
        app = XCUIApplication()
        app.launchArguments = ["-SahraTemporaryLibrary", "-AppleLanguages", "(en)", "-SahraAppearance", "dark"]
        app.launch()
        // Has no effect without an app on screen.
        XCUIDevice.shared.orientation = .portrait
        XCTAssertTrue(app.staticTexts["What are we watching tonight?"].waitForExistence(timeout: 20))
        sleep(2)
        snap("\(device)-01-first-visit")
    }

    @MainActor func testWatching() throws {
        try launch()
        let resume = app.buttons["resume"].firstMatch
        XCTAssertTrue(resume.waitForExistence(timeout: 90))
        sleep(4)
        snap("\(device)-02-home")
        app.swipeUp()
        sleep(1)
        snap("\(device)-03-home-more")
        app.swipeDown()

        resume.tap()
        let play = app.buttons["player.playPause"].firstMatch
        XCTAssertTrue(play.waitForExistence(timeout: 20))
        sleep(2)
        snap("\(device)-04-player-portrait")
        XCUIDevice.shared.orientation = .landscapeLeft
        sleep(2)
        reveal(play)
        snap("\(device)-05-player")
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.22)).tap()
        sleep(2)
        snap("\(device)-06-player-calm")
        XCTAssertFalse(play.exists, "Hidden controls must not be offered to VoiceOver")
        reveal(play)
        app.buttons["player.subtitles"].firstMatch.tap()
        XCTAssertTrue(app.buttons["panel.close"].firstMatch.waitForExistence(timeout: 10))
        sleep(1)
        snap("\(device)-07-subtitles")
        app.buttons["panel.close"].firstMatch.tap()
        sleep(1)
        reveal(play)
        app.buttons["player.more"].firstMatch.tap()
        XCTAssertTrue(app.buttons["panel.close"].firstMatch.waitForExistence(timeout: 10))
        sleep(1)
        snap("\(device)-08-more")
        app.buttons["panel.close"].firstMatch.tap()
        sleep(1)

        // Double tap on the right goes forward, a drag seeks, a hold doubles the speed.
        let screen: XCUIApplication = app
        reveal(play)
        screen.coordinate(withNormalizedOffset: CGVector(dx: 0.86, dy: 0.45)).doubleTap()
        usleep(250_000)
        snap("\(device)-09-skip")
        sleep(1)
        screen.coordinate(withNormalizedOffset: CGVector(dx: 0.35, dy: 0.4)).press(forDuration: 0.05, thenDragTo: screen.coordinate(withNormalizedOffset: CGVector(dx: 0.6, dy: 0.4)), withVelocity: .slow, thenHoldForDuration: 0.2)
        sleep(1)
        XCUIDevice.shared.orientation = .portrait
        sleep(1)
        reveal(play)
        app.buttons["player.close"].firstMatch.tap()
        XCTAssertTrue(app.buttons["settings"].firstMatch.waitForExistence(timeout: 10))
    }

    @MainActor private func reveal(_ button: XCUIElement) {
        if !button.exists || !button.isHittable { app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.22)).tap() }
        _ = button.waitForExistence(timeout: 5)
        usleep(500_000)
    }

    /// iPad and iPhone Duo have a bar that the test tool does not call a tab bar.
    @MainActor private var library: XCUIElement {
        let tab = app.tabBars.buttons["Library"].firstMatch
        return tab.exists ? tab : app.buttons["Library"].firstMatch
    }

    @MainActor func testLibraryAndMusic() throws {
        try launch(dark: false)
        XCTAssertTrue(app.buttons["resume"].firstMatch.waitForExistence(timeout: 90))
        sleep(3)
        snap("\(device)-10-home-light")
        library.tap()
        sleep(2)
        snap("\(device)-11-library")
        let song = app.buttons["item.After Midnight.mp3"].firstMatch
        if !song.isHittable { app.swipeUp() }
        if song.waitForExistence(timeout: 5) {
            song.tap()
            XCTAssertTrue(app.buttons["listening.playPause"].firstMatch.waitForExistence(timeout: 15))
            sleep(3)
            snap("\(device)-12-listening")
            app.buttons["listening.close"].firstMatch.tap()
            sleep(2)
            snap("\(device)-13-mini-player")
        }
    }

    @MainActor func testSettings() throws {
        try launch()
        XCTAssertTrue(app.buttons["settings"].firstMatch.waitForExistence(timeout: 60))
        app.buttons["settings"].firstMatch.tap()
        sleep(1)
        snap("\(device)-14-settings")
        app.staticTexts["Subtitles"].firstMatch.tap()
        sleep(1)
        snap("\(device)-15-settings-subtitles")
    }

    @MainActor func testArabic() throws {
        try launch(language: "ar")
        let resume = app.buttons["resume"].firstMatch
        XCTAssertTrue(resume.waitForExistence(timeout: 90))
        sleep(4)
        snap("\(device)-16-arabic-home")
        resume.tap()
        XCTAssertTrue(app.buttons["player.playPause"].firstMatch.waitForExistence(timeout: 20))
        sleep(3)
        snap("\(device)-17-arabic-controls")
        app.buttons["player.subtitles"].firstMatch.tap()
        XCTAssertTrue(app.buttons["panel.close"].firstMatch.waitForExistence(timeout: 10))
        sleep(1)
        snap("\(device)-17-arabic-player")
    }

    /// The film brings a subtitle file next to it. Nobody asks for it, and it is there.
    @MainActor func testSubtitlesAndLandscape() throws {
        try launch(language: "ar")
        XCTAssertTrue(app.buttons["resume"].firstMatch.waitForExistence(timeout: 90))
        XCUIDevice.shared.orientation = .landscapeLeft
        sleep(3)
        snap("\(device)-19-landscape-home")
        let film = app.buttons["item.Low.Tide.2024.1080p.BluRay.x264-SAHRA.mp4"].firstMatch
        if !film.isHittable { app.swipeUp() }
        film.tap()
        XCTAssertTrue(app.buttons["player.playPause"].firstMatch.waitForExistence(timeout: 30))
        sleep(6)
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.22)).tap()
        sleep(1)
        snap("\(device)-20-film-with-subtitles")
        XCUIDevice.shared.orientation = .portrait
    }

    /// The tests in SahraTests listen to the clock. This one looks: MKV and WebM have to put a moving picture on the screen.
    @MainActor func testTheOtherEngineShowsAPicture() throws {
        let clips = try XCTUnwrap(Bundle(for: TourTests.self).url(forResource: "Clips", withExtension: nil))
        for (index, name) in ["Clip One.mkv", "Clip Two.webm", "Clip Three.mkv", "Long Film.mkv", "Silent.mkv"].enumerated() {
            app = XCUIApplication()
            app.launchArguments = ["-SahraTemporaryLibrary", "-SahraSamples", clips.path, "-AppleLanguages", "(en)", "-SahraAppearance", "dark"]
            app.launch()
            XCUIDevice.shared.orientation = .portrait
            XCTAssertTrue(app.buttons["item.\(name)"].firstMatch.waitForExistence(timeout: 90))
            library.tap()
            sleep(2)
            // The home screen behind may still hold a copy that runs off the edge.
            let copies = app.buttons.matching(identifier: "item.\(name)").allElementsBoundByIndex
            (copies.last { app.frame.contains($0.frame) } ?? copies[0]).tap()
            sleep(8)
            let first = middle()
            snap("\(device)-2\(index + 1)-clip")
            sleep(2)
            let second = middle()
            XCTAssertGreaterThan(first.max() ?? 0, 60, "\(name) stays black")
            // The long film crosses the screen once in half an hour, which two seconds do not show.
            if !name.hasPrefix("Long") { XCTAssertNotEqual(first, second, "\(name) does not move") }
            app.terminate()
        }
    }

    /// A few brightness values from the middle of the screen, where the picture is.
    @MainActor private func middle() -> [UInt8] {
        guard let image = XCUIScreen.main.screenshot().image.cgImage else { return [] }
        let area = CGRect(x: Double(image.width) * 0.1, y: Double(image.height) * 0.45, width: Double(image.width) * 0.8, height: Double(image.height) * 0.1)
        guard let part = image.cropping(to: area) else { return [] }
        var pixels = [UInt8](repeating: 0, count: 32 * 8)
        pixels.withUnsafeMutableBytes { bytes in
            CGContext(data: bytes.baseAddress, width: 32, height: 8, bitsPerComponent: 8, bytesPerRow: 32, space: CGColorSpaceCreateDeviceGray(), bitmapInfo: 0)?
                .draw(part, in: CGRect(x: 0, y: 0, width: 32, height: 8))
        }
        return pixels
    }

    @MainActor func testLargeText() throws {
        try launch(extra: ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"])
        XCTAssertTrue(app.buttons["resume"].firstMatch.waitForExistence(timeout: 90))
        sleep(3)
        snap("\(device)-18-large-text")
    }

    /// Settings, the page that explains Barq, its one question, its home, and back again.
    @MainActor func testBarq() throws {
        try launch()
        XCTAssertTrue(app.buttons["settings"].firstMatch.waitForExistence(timeout: 90))
        app.buttons["settings"].firstMatch.tap()
        let card = app.buttons["settings.barq"].firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 20))
        sleep(2)
        snap("\(device)-20-settings-barq")
        card.tap()
        let start = app.buttons["barq.start"].firstMatch
        XCTAssertTrue(start.waitForExistence(timeout: 30))
        sleep(3)
        snap("\(device)-21-barq-intro")
        start.tap()
        let name = app.textFields["Your name"].firstMatch
        if name.waitForExistence(timeout: 15) {
            sleep(1)
            snap("\(device)-22-barq-name")
            name.tap()
            name.typeText("Mustafa\n")
        }
        XCTAssertTrue(app.buttons["Receive"].firstMatch.waitForExistence(timeout: 15))
        sleep(1)
        snap("\(device)-23-barq-home")
        app.buttons["Send"].firstMatch.tap()
        let mine = app.buttons["My Films"].firstMatch
        XCTAssertTrue(mine.waitForExistence(timeout: 15))
        sleep(1)
        snap("\(device)-24-barq-send")
        mine.tap()
        let films = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'pick.' AND identifier != 'pick.next'"))
        XCTAssertTrue(films.firstMatch.waitForExistence(timeout: 20))
        sleep(2)
        films.element(boundBy: 0).tap()
        films.element(boundBy: 1).tap()
        let next = app.buttons["pick.next"].firstMatch
        XCTAssertTrue(next.waitForExistence(timeout: 20))
        snap("\(device)-25-barq-films")
        next.tap()
        XCTAssertTrue(app.staticTexts["Who gets it?"].firstMatch.waitForExistence(timeout: 20))
        sleep(2)
        snap("\(device)-26-barq-who")
    }

    /// Touching a film for a moment offers to send it, and Barq opens with it.
    @MainActor func testSendingFromTheLibrary() throws {
        try launch()
        sleep(20)
        library.tap()
        let film = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'item.Low.Tide'")).firstMatch
        XCTAssertTrue(film.waitForExistence(timeout: 90))
        sleep(3)
        film.press(forDuration: 1.2)
        let send = app.buttons["Send with Barq"].firstMatch
        XCTAssertTrue(send.waitForExistence(timeout: 20))
        snap("\(device)-27-film-menu")
        send.tap()
        // The page that explains Barq comes only the first time.
        let start = app.buttons["barq.start"].firstMatch
        if start.waitForExistence(timeout: 12) { start.tap() }
        sleep(4)
        snap("\(device)-27-film-sending")
    }

    /// One tap where the play button sits, while no button is to be seen. Without questions to the app, which cost this test its patience:
    /// the pictures show whether the film stopped, and that the buttons came with it.
    @MainActor func testOneTapInTheMiddle() throws {
        try launch(extra: ["-SahraOpen", "Caravan"])
        app.launchArguments.removeAll { $0 == "-SahraKeepsControls" }
        app.launch()
        let middle = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        sleep(45)
        snap("\(device)-28-tap-before")
        middle.tap()
        sleep(3)
        snap("\(device)-28-tap-stopped")
        sleep(6)
        snap("\(device)-28-tap-still-stopped")
        middle.tap()
        sleep(8)
        snap("\(device)-28-tap-going-on")
    }

    @MainActor func testSearchingFiles() throws {
        let samples = try XCTUnwrap(Bundle(for: TourTests.self).url(forResource: "Samples", withExtension: nil))
        app = XCUIApplication()
        app.launchArguments = ["-SahraTemporaryLibrary", "-SahraSearchFolder", samples.path, "-AppleLanguages", "(en)", "-AppleLocale", "en_US", "-SahraAppearance", "light"]
        app.launch()
        XCUIDevice.shared.orientation = .portrait
        let tab = app.tabBars.buttons["Search"].firstMatch
        XCTAssertTrue((tab.exists ? tab : app.buttons["Search"].firstMatch).waitForExistence(timeout: 60))
        (tab.exists ? tab : app.buttons["Search"].firstMatch).tap()
        sleep(3)
        snap("\(device)-29-search")
        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText("tide")
        let hit = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'hit.Low.Tide'")).firstMatch
        XCTAssertTrue(hit.waitForExistence(timeout: 20))
        sleep(1)
        snap("\(device)-30-search-files")
        hit.tap()
        XCTAssertTrue(app.buttons["player.playPause"].firstMatch.waitForExistence(timeout: 30), "One tap plays it")
        sleep(2)
        snap("\(device)-31-search-plays")
    }

    @MainActor func testNews() throws {
        for (language, dark) in [("en", true), ("ar", false)] {
            app = XCUIApplication()
            app.launchArguments = ["-SahraTemporaryLibrary", "-SahraNews", "-AppleLanguages", "(\(language))", "-SahraAppearance", dark ? "dark" : "light"]
            app.launch()
            sleep(12)
            snap("\(device)-32-news-\(language)")
        }
    }
}
