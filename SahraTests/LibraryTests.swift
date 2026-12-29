import Foundation
import SahraCore
import Testing
@testable import Sahra

@Suite(.serialized) struct LibraryTests {
    @Test func readsWhatIsInsideAFile() async throws {
        let model = AppModel.temporary()
        let item = try await model.add(try Fixture.url("mkv-hevc-ac3-subs.mkv"))
        #expect(item.container == .matroska)
        #expect(item.videoCodec == "HEVC")
        #expect(item.width == 640 && item.height == 360)
        #expect(abs(item.duration - 12) < 0.5)
        #expect(abs(item.frameRate - 24) < 0.1)
        #expect(item.audioTracks.map(\.codec) == ["Dolby Digital", "AAC"])
        #expect(item.subtitleTracks.map { $0.language.map(LanguageTag.base) } == ["en", "ar"])
        #expect(item.hasArtwork)
        #expect(await ArtworkStore.shared.image(for: item.id, pixels: 360) != nil)
    }

    @Test func readsSongDetailsAndCover() async throws {
        let model = AppModel.temporary()
        let item = try await model.add(try Fixture.url("mp3.mp3"))
        #expect(item.kind == .audio)
        #expect(item.title == "Night Drive")
        #expect(item.artist == "Test Artist")
        #expect(item.album == "Test Album")
        #expect(item.hasArtwork)
    }

    @Test func aWrongExtensionIsSeenThrough() async throws {
        let model = AppModel.temporary()
        let item = try await model.add(try Fixture.copy("mkv-h264-aac.mkv", as: "Really a Matroska.mp4"))
        #expect(item.container == .matroska)
        #expect(await MediaInspector.engineChoice(for: try Fixture.copy("mkv-h264-aac.mkv", as: "x.mp4"), container: nil).primary == .universal)
    }

    @Test func theSameFileIsRecognisedUnderAnotherName() async throws {
        let model = AppModel.temporary()
        let item = try await model.add(try Fixture.copy("mp4-h264-aac.mp4", as: "One.mp4"))
        item.position = 7
        let again = try await model.add(try Fixture.copy("mp4-h264-aac.mp4", as: "Two.mp4"))
        #expect(again.id == item.id)
        #expect(again.position == 7)
        #expect(model.library.items().count == 1)
    }

    @Test func removingNeverTouchesTheOriginal() async throws {
        let model = AppModel.temporary()
        let url = try Fixture.copy("mp4-h264-aac.mp4")
        let item = try await model.add(url)
        model.library.remove([item], deletingFiles: true)
        #expect(model.library.items().isEmpty)
        #expect(FileManager.default.fileExists(atPath: url.path))
    }

    @Test func rubbishIsTurnedAway() async throws {
        let model = AppModel.temporary()
        let url = FileManager.default.temporaryDirectory.appending(path: "notes-\(UUID()).docx")
        try Data("hello".utf8).write(to: url)
        #expect(await model.library.add([url]).isEmpty)
        #expect(model.library.problem == .notMedia(url.lastPathComponent))
        #expect(throws: ImportProblem.badLink) { try model.library.addLink("not a link") }
        #expect(throws: ImportProblem.badLink) { try model.library.addLink("file:///etc/passwd") }
    }

    @Test func aSharedCopyMovesInsteadOfDoubling() async throws {
        let model = AppModel.temporary()
        let inbox = AppFolders.inbox
        try FileManager.default.createDirectory(at: inbox, withIntermediateDirectories: true)
        let name = "Shared-\(UUID().uuidString.prefix(6)).mp4"
        let shared = inbox.appending(path: name)
        try FileManager.default.copyItem(at: try Fixture.url("mp4-h264-aac.mp4"), to: shared)
        let item = try #require(await model.library.receive(shared))
        #expect(!FileManager.default.fileExists(atPath: shared.path))
        #expect(item.location == .ownFolder(path: name))
        // Shared once more: the copy goes, the entry stays.
        try FileManager.default.copyItem(at: try Fixture.url("mp4-h264-aac.mp4"), to: shared)
        #expect(await model.library.receive(shared)?.id == item.id)
        #expect(!FileManager.default.fileExists(atPath: shared.path))
        await model.library.waitForInspection()
        model.library.remove([item], deletingFiles: true)
        #expect(!FileManager.default.fileExists(atPath: AppFolders.own.appending(path: name).path))
    }

    @Test func aLinkedFolderIsKeptInStep() async throws {
        let model = AppModel.temporary()
        let first = try Fixture.copy("mp4-h264-aac.mp4", as: "Show.S01E01.mp4")
        let folder = first.deletingLastPathComponent()
        await model.library.link(folder: folder)
        await model.library.waitForInspection()
        #expect(model.library.items().map(\.seriesName) == ["Show"])
        #expect(model.library.items().first?.fileSize ?? 0 > 0)
        try FileManager.default.copyItem(at: try Fixture.url("mkv-h264-aac.mkv"), to: folder.appending(path: "Show.S01E02.mkv"))
        model.library.refresh()
        await model.library.waitForRefresh()
        #expect(Set(model.library.items().compactMap(\.episode)) == [1, 2])
    }

    @Test func aCrashDoesNotLoseThePosition() async throws {
        let model = AppModel.temporary()
        let item = try await model.add(try Fixture.url("mp4-h264-aac.mp4"))
        let name = "test-\(UUID())"
        let store = try #require(UserDefaults(suiteName: name))
        defer { store.removePersistentDomain(forName: name) }
        PlaybackCheckpoint(id: item.id, position: 7.5, duration: 12, date: Date()).store(in: store)
        model.library.restore(PlaybackCheckpoint.read(from: store))
        #expect(item.position == 7.5)
        #expect(item.isInProgress)
    }

    @Test func settingsSurviveAnUpdateThatAddsNewOnes() throws {
        let name = "test-\(UUID())"
        let store = try #require(UserDefaults(suiteName: name))
        defer { store.removePersistentDomain(forName: name) }
        // Written by an older version that knew only one of today's settings.
        store.set(Data(#"{"skipSeconds":30}"#.utf8), forKey: "preferences.playback")
        let preferences = Preferences(store: store)
        #expect(preferences.playback.skipSeconds == 30)
        #expect(preferences.playback.resumes)
        preferences.subtitles.size = 1.4
        #expect(Preferences(store: store).subtitles.size == 1.4)
    }
}
