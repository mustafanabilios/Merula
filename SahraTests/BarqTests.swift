import Foundation
import SahraCore
import Testing
@testable import BarqKit
@testable import Sahra

/// What Merula promises when a film travels: nothing is copied, nothing is lost, and what comes is in the library.
@Suite(.serialized)
struct BarqTests {
    private var received: URL { AppFolders.own.appending(path: "Received", directoryHint: .isDirectory) }

    @Test func aFilmIsSentFromWhereItIs() async throws {
        let film = try Fixture.copy("mp4-h264-aac.mp4", as: "The Night Bus (2025).mp4")
        let size = try #require(try film.resourceValues(forKeys: [.fileSizeKey]).fileSize)
        let host = BarqHost.shared
        host.open(from: .library, sending: [BarqParcel(url: film, name: film.lastPathComponent)])
        let flow = try #require(host.flow)
        #expect(flow.screen == .sendWho)
        let file = try #require(flow.selection.files.first)
        #expect(file.name == "The Night Bus (2025).mp4")
        #expect(file.size == Int64(size), "A link has to count as big as its film")
        #expect(try Data(contentsOf: file.url) == Data(contentsOf: film))
        #expect((try? FileManager.default.destinationOfSymbolicLink(atPath: file.url.path)) != nil, "A film must not be copied")
        host.close()
        host.closed()
        #expect(!FileManager.default.fileExists(atPath: file.url.path))
        #expect(FileManager.default.fileExists(atPath: film.path), "The film itself has to stay")
        #expect(host.door == nil && host.flow == nil)
    }

    /// Barq throws its copies away after a transfer. Here they are links.
    @Test func cleaningUpNeverReachesTheFilm() async throws {
        let film = try Fixture.copy("mp4-h264-aac.mp4", as: "Caravan.mp4")
        let host = BarqHost.shared
        host.open(from: .library, sending: [BarqParcel(url: film, name: "Caravan.mp4")])
        let inbox = AppFolders.inbox.appending(path: "keep.txt")
        try FileManager.default.createDirectory(at: AppFolders.inbox, withIntermediateDirectories: true)
        try Data("keep".utf8).write(to: inbox)
        FileStore.cleanCaches()
        #expect(FileManager.default.fileExists(atPath: film.path))
        #expect(FileManager.default.fileExists(atPath: inbox.path), "Films opened from other apps wait in the Inbox")
        host.close()
        host.closed()
    }

    @Test func subtitlesGoAlong() async throws {
        let model = AppModel.temporary()
        let film = try Fixture.copy("mp4-h264-aac.mp4", as: "Harbour Lights S01E01.mp4")
        let line = Data("1\n00:00:01,000 --> 00:00:02,000\nHello\n".utf8)
        try line.write(to: film.deletingLastPathComponent().appending(path: "Harbour Lights S01E01.en.srt"))
        let item = try await model.add(film)
        let old = try model.library.store(line, named: "first.srt", language: "ar", origin: .online, for: item)
        let new = try model.library.store(line, named: "second.srt", language: "ar", origin: .online, for: item)
        var files = await BarqDoor.subtitles(of: item, at: film)
        #expect(files.map(\.name) == ["Harbour Lights S01E01.ar.srt", "Harbour Lights S01E01.en.srt"], "One for each language")
        #expect(files.first?.file.lastPathComponent == "\(new.id.uuidString).srt")
        item.subtitleChoice = .file(old.id)
        files = await BarqDoor.subtitles(of: item, at: film)
        #expect(files.first?.file.lastPathComponent == "\(old.id.uuidString).srt", "The one this person reads")
        // Merula on the other phone has to recognise them.
        let matches = SidecarMatcher.matches(for: film, among: files.map { URL(filePath: "/v/" + $0.name) })
        #expect(Set(matches.compactMap(\.language)) == ["ar", "en"])
    }

    @Test func picturesGoToPhotosAndFilmsStay() {
        func arrived(_ names: String..., info: PhotoInfo? = nil) -> [Arrived] { names.map { Arrived(url: URL(filePath: "/x/" + $0), name: $0, info: info) } }
        #expect(BarqHost.belongsInPhotos(arrived("IMG_1.heic")))
        #expect(BarqHost.belongsInPhotos(arrived("IMG_1.heic", "IMG_1.mov")), "A Live Photo")
        #expect(!BarqHost.belongsInPhotos(arrived("Film.mp4")))
        #expect(!BarqHost.belongsInPhotos(arrived("Film.mkv")))
        #expect(!BarqHost.belongsInPhotos(arrived("Film.ar.srt")))
        #expect(!BarqHost.belongsInPhotos([]))
    }

    @Test func whatArrivesIsInTheLibrary() async throws {
        let model = AppModel.temporary()
        BarqDoor.connect(to: model)
        try? FileManager.default.removeItem(at: received)
        let film = try Fixture.copy("mkv-h264-aac.mkv", as: "Second Orbit (2026).mkv")
        let twin = try Fixture.copy("mkv-h264-aac.mkv", as: "Again.mkv")
        let result = await FileStore.finalize([(url: film, name: "Second Orbit (2026).mkv")])
        #expect(result.files == 1 && result.photos == 0)
        #expect(await eventually(within: 20) { !model.library.items().isEmpty })
        let item = try #require(model.library.items().first)
        #expect(item.location == .ownFolder(path: "Received/Second Orbit (2026).mkv"))
        #expect(BarqHost.shared.films.map(\.lastPathComponent) == ["Second Orbit (2026).mkv"])

        _ = await FileStore.finalize([(url: twin, name: "Again.mkv")])
        let second = received.appending(path: "Again.mkv")
        #expect(await eventually(within: 20) { !FileManager.default.fileExists(atPath: second.path) }, "The same film is not kept twice")
        #expect(model.library.items().count == 1)
        #expect(FileManager.default.fileExists(atPath: received.appending(path: "Second Orbit (2026).mkv").path))
        try? FileManager.default.removeItem(at: received)
    }

    @Test func thePageForBrowsersIsThere() async throws {
        let server = WebServer(deviceName: "Test")
        _ = try await server.start()
        defer { server.stop() }
        let (page, _) = try await URLSession.shared.data(from: try #require(URL(string: "http://127.0.0.1:\(server.port)/?k=\(server.token)")))
        #expect(String(decoding: page, as: UTF8.self).contains("<title>Barq</title>"))
    }
}

struct FileSearchTests {
    @Test func findsFilmsInAFolderWithoutAddingThem() async throws {
        let film = try Fixture.copy("mp4-h264-aac.mp4", as: "Low.Tide.2024.1080p.mp4")
        let folder = film.deletingLastPathComponent(), inside = folder.appending(path: "More", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: inside, withIntermediateDirectories: true)
        try FileManager.default.copyItem(at: Fixture.url("mkv-h264-aac.mkv"), to: inside.appending(path: "البحر الهادئ.mkv"))
        try Data().write(to: folder.appending(path: "Low Tide notes.txt"))
        let store = try #require(UserDefaults(suiteName: "search-test")), files: FileSearch
        store.removePersistentDomain(forName: "search-test")
        files = FileSearch(store: store)
        #expect(await files.add(folder))
        #expect(await files.add(folder))
        #expect(files.places.count == 1, "The same folder twice is one place")

        #expect(files.hits(for: "low tide", without: []).map(\.name) == ["Low.Tide.2024.1080p.mp4"])
        #expect(files.hits(for: "", without: []).isEmpty)
        let arabic = try #require(files.hits(for: "البحر", without: []).first)
        #expect(arabic.folder.hasSuffix("› More"))

        let model = AppModel.temporary()
        #expect(model.library.items().isEmpty)
        let hit = try #require(files.hits(for: "tide", without: []).first)
        let lease = await files.open(hit)
        let item = try #require(await model.library.add([hit.url]).first)
        withExtendedLifetime(lease) {}
        #expect(files.hits(for: "tide", without: [FileSearch.mark(item.fileName, item.fileSize)]).isEmpty, "What the library has is not offered again")
        #expect(FileSearch(store: store).places == files.places, "Asked for once, remembered")
        files.remove(files.places[0])
        #expect(files.hits(for: "tide", without: []).isEmpty)
    }

    /// The site has every page in English and Arabic, and nothing else.
    @Test func thePagesOfTheWebsite() {
        #expect(MerulaPages.page("merula/privacy", language: "en").absoluteString == "https://mnapp.pages.dev/merula/privacy")
        #expect(MerulaPages.page("merula/support", language: "ar").absoluteString == "https://mnapp.pages.dev/ar/merula/support")
        #expect(MerulaPages.page("merula", language: "de") == MerulaPages.page("merula", language: nil))
    }

    @Test func theNewsAreAboutThisVersion() {
        #expect(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String == WhatsNew.version)
        #expect(WhatsNew.rows.count <= 4)
    }
}
