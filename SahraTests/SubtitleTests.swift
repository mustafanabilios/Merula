import Foundation
import SahraCore
import Testing
@testable import Sahra

@Suite(.serialized) struct SubtitleTests {
    init() async { await WarmUp.done() }

    private func texts(_ player: PlaybackCenter) -> [String] {
        player.subtitles.visible.compactMap { if case .text(let runs, _) = $0.content { runs.map(\.text).joined() } else { nil } }
    }

    private func arabicFirst(_ model: AppModel) { model.preferences.subtitles.primaryLanguage = "ar"; model.preferences.subtitles.secondaryLanguage = "en" }

    @Test(.timeLimit(.minutes(4))) func theRightEmbeddedTrackComesOnByItself() async throws {
        let model = AppModel.temporary()
        arabicFirst(model)
        let player = model.player
        let item = try await model.add(try Fixture.url("mkv-hevc-ac3-subs.mkv"))
        defer { player.stop() }
        #expect(item.subtitleTracks.count == 2)
        player.play(item)
        #expect(await eventually { player.subtitles.isOn })
        #expect(await eventually { texts(player) == ["السطر الأول بالعربية"] }, "visible: \(texts(player)) at \(player.clock.time)")

        // The other one by hand, and the choice is remembered.
        let english = try #require(player.subtitles.embedded.first { LanguageTag.matches($0.language, "en") })
        player.subtitles.select(.embedded(english.id))
        #expect(await eventually { texts(player).first?.contains("English line") == true }, "visible: \(texts(player)) at \(player.clock.time)")
        #expect(item.subtitleChoice == .embedded(english.id))
        #expect(player.subtitles.selectSecondForTest(player))
        #expect(await eventually { !player.subtitles.secondVisible.isEmpty || player.clock.time > 9.5 })
        report("SUBS|SRT + ASS in MKV|universal|yes")
    }

    @Test(.timeLimit(.minutes(4)), arguments: ["mkv-h264-pgs.mkv", "mkv-h264-vobsub.mkv"]) func pictureSubtitlesAreShown(file: String) async throws {
        let model = AppModel.temporary()
        arabicFirst(model)
        let player = model.player
        let item = try await model.add(try Fixture.url(file))
        defer { player.stop() }
        player.play(item)
        #expect(await eventually { player.subtitles.isOn })
        let shown = await eventually {
            if case .picture(let picture)? = player.subtitles.visible.first?.content { return picture.image.width > 40 && picture.frame.midY > 0.5 }
            return false
        }
        #expect(shown, "nothing visible at \(player.clock.time)")
        report("SUBS|\(file)|universal|\(shown ? "yes" : "no")")
    }

    /// Film opens, subtitles are there: a file beside the video, in both engines, in old Arabic encoding.
    @Test(.timeLimit(.minutes(4)), arguments: ["mp4-h264-aac.mp4", "mkv-h264-aac.mkv"]) func aFileBesideTheVideoIsFound(file: String) async throws {
        let model = AppModel.temporary()
        arabicFirst(model)
        let player = model.player
        let video = try Fixture.copy(file, as: "Low Tide 2024." + (file as NSString).pathExtension)
        let text = "1\n00:00:00,000 --> 00:00:06,000\nمرحبا بكم\n\n2\n00:00:06,000 --> 00:00:11,000\nإلى اللقاء\n"
        try #require(text.data(using: .init(rawValue: CFStringConvertEncodingToNSStringEncoding(CFStringConvertWindowsCodepageToEncoding(1256)))))
            .write(to: video.deletingPathExtension().appendingPathExtension("ar.srt"))
        let item = try await model.add(video)
        defer { player.stop() }
        player.play(item)
        #expect(await eventually { texts(player) == ["مرحبا بكم"] }, "visible: \(texts(player)), files \(player.subtitles.files)")
        #expect(item.subtitleFiles.count == 1)

        player.seek(to: 7)
        #expect(await eventually { texts(player) == ["إلى اللقاء"] })
        // Two seconds later than written: the first line is still on.
        player.pause()
        player.seek(to: 6.5)
        #expect(await eventually { texts(player) == ["إلى اللقاء"] })
        player.subtitles.setOffset(2)
        #expect(await eventually { texts(player) == ["مرحبا بكم"] })
        #expect(item.subtitleOffset == 2)
        player.subtitles.select(.off)
        #expect(texts(player).isEmpty)
    }

    // MARK: Online

    nonisolated struct FakeProvider: SubtitleProvider {
        let name = "Fake"
        var isConfigured = true
        var candidates: [SubtitleCandidate] = []
        var error: WebError?

        func search(_ query: SubtitleQuery) async throws -> [SubtitleCandidate] {
            if let error { throw error }
            return candidates
        }

        func download(_ candidate: SubtitleCandidate, for identity: MediaIdentity) async throws -> SubtitleDownload {
            SubtitleDownload(data: Data("1\n00:00:00,000 --> 00:00:11,000\n\(candidate.releaseName)\n".utf8), fileName: "x.srt")
        }
    }

    private func film(_ model: AppModel) async throws -> MediaItem {
        let item = try await model.add(try Fixture.copy("mp4-h264-aac.mp4", as: "Low.Tide.2024.1080p.WEB-DL.H264-ABC.mp4"))
        // The clip is short, so its length alone would not make it a film.
        item.kind = .movie
        return item
    }

    @Test(.timeLimit(.minutes(4))) func aSureMatchLoadsWithoutAsking() async throws {
        let good = SubtitleCandidate(provider: "Fake", reference: "1", language: "ar", releaseName: "Low.Tide.2024.WEB-DL-ABC")
        let model = AppModel.temporary(service: SubtitleService(providers: [FakeProvider(candidates: [good])]))
        arabicFirst(model)
        let item = try await film(model)
        defer { model.player.stop() }
        model.player.play(item)
        #expect(await eventually { texts(model.player) == ["Low.Tide.2024.WEB-DL-ABC"] })
        #expect(item.subtitleFiles.first?.origin == .online)
    }

    /// English lies next to the film, but Arabic comes first in Settings: English helps out until Arabic has arrived.
    @Test(.timeLimit(.minutes(4))) func theMainLanguageFromOnlineReplacesTheSecondOne() async throws {
        let good = SubtitleCandidate(provider: "Fake", reference: "3", language: "ar", releaseName: "Low.Tide.2024.BluRay-XYZ")
        let model = AppModel.temporary(service: SubtitleService(providers: [FakeProvider(candidates: [good])]))
        arabicFirst(model)
        let video = try Fixture.copy("mkv-h264-aac.mkv", as: "Low.Tide.2024.1080p.WEB-DL.H264-ABC.mkv")
        try Data("1\n00:00:00,000 --> 00:00:11,000\nGood evening\n".utf8).write(to: video.deletingPathExtension().appendingPathExtension("en.srt"))
        let item = try await model.add(video)
        item.kind = .movie
        defer { model.player.stop() }
        model.player.play(item)
        #expect(await eventually { texts(model.player) == ["Low.Tide.2024.BluRay-XYZ"] }, "shown: \(texts(model.player))")
        #expect(Set(item.subtitleFiles.compactMap(\.language)) == ["ar", "en"])
    }

    @Test(.timeLimit(.minutes(4))) func withoutAnAnswerTheSecondLanguageStays() async throws {
        let model = AppModel.temporary(service: SubtitleService(providers: [FakeProvider(error: .offline)]))
        arabicFirst(model)
        let video = try Fixture.copy("mkv-h264-aac.mkv", as: "Low.Tide.2024.1080p.WEB-DL.H264-ABC.mkv")
        try Data("1\n00:00:00,000 --> 00:00:11,000\nGood evening\n".utf8).write(to: video.deletingPathExtension().appendingPathExtension("en.srt"))
        let item = try await model.add(video)
        item.kind = .movie
        defer { model.player.stop() }
        model.player.play(item)
        #expect(await eventually { texts(model.player) == ["Good evening"] })
    }

    /// Nobody has been told yet what a search sends, so there is a question first and nothing goes out.
    @Test(.timeLimit(.minutes(4))) func nothingIsSentBeforeTheQuestionIsAnswered() async throws {
        let good = SubtitleCandidate(provider: "Fake", reference: "4", language: "ar", releaseName: "Low.Tide.2024.WEB-DL-ABC")
        let model = AppModel.temporary(service: SubtitleService(providers: [FakeProvider(candidates: [good])]))
        arabicFirst(model)
        model.preferences.subtitles.knowsAboutOnline = false
        let item = try await film(model)
        defer { model.player.stop() }
        model.player.play(item)
        #expect(await eventually { model.player.subtitles.asksAboutOnline })
        #expect(item.subtitleFiles.isEmpty && model.player.subtitles.status == .idle)
        model.player.subtitles.answerAboutOnline(true)
        #expect(await eventually { texts(model.player) == ["Low.Tide.2024.WEB-DL-ABC"] })
        #expect(model.preferences.subtitles.knowsAboutOnline)
    }

    @Test(.timeLimit(.minutes(4))) func anUnsureMatchIsOfferedInstead() async throws {
        let other = SubtitleCandidate(provider: "Fake", reference: "2", language: "ar", releaseName: "High.Tide.1987.DVDRip")
        let model = AppModel.temporary(service: SubtitleService(providers: [FakeProvider(candidates: [other])]))
        arabicFirst(model)
        let item = try await film(model)
        defer { model.player.stop() }
        model.player.play(item)
        #expect(await eventually { model.player.subtitles.status == .needsChoice })
        #expect(!model.player.subtitles.isOn)
        let result = try #require(model.player.subtitles.results.first)
        model.player.subtitles.use(result)
        #expect(await eventually { texts(model.player) == ["High.Tide.1987.DVDRip"] })
    }

    @Test func servicesAreLeftAloneAfterTooManyRequests() async throws {
        let service = SubtitleService(providers: [FakeProvider(error: .limitReached(retryAfter: 60))])
        let query = SubtitleQuery(identity: MediaIdentity(title: "Low Tide"), fileName: "x.mkv", movieHash: nil, languages: ["ar"])
        await #expect(throws: SubtitleService.Failure.limitReached) { try await service.search(query, framesPerSecond: nil) }
        await #expect(throws: SubtitleService.Failure.limitReached) { try await service.search(query, framesPerSecond: nil) }
        let empty = SubtitleService(providers: [FakeProvider(isConfigured: false)])
        #expect(!empty.isConfigured)
        await #expect(throws: SubtitleService.Failure.notConfigured) { try await empty.search(query, framesPerSecond: nil) }
    }
}

private extension SubtitleController {
    /// Turns the Arabic track on as the second language.
    func selectSecondForTest(_ player: PlaybackCenter) -> Bool {
        guard let arabic = embedded.first(where: { LanguageTag.matches($0.language, "ar") }) else { return false }
        selectSecond(.embedded(arabic.id))
        return secondChoice == .embedded(arabic.id)
    }
}
