import Foundation
import Testing
@testable import SahraCore

@Suite struct ContainerSnifferTests {
    private func bytes(_ head: [UInt8], _ text: String = "", pad: Int = 64) -> Data {
        Data(head + Array(text.utf8) + [UInt8](repeating: 0, count: pad))
    }

    @Test func recognisesContainersBySignature() {
        #expect(ContainerSniffer.sniff(head: bytes([0, 0, 0, 0x20], "ftypisom")) == .mp4)
        #expect(ContainerSniffer.sniff(head: bytes([0, 0, 0, 0x14], "ftypqt  ")) == .quickTime)
        #expect(ContainerSniffer.sniff(head: bytes([0, 0, 0, 0x14], "ftyp3gp5")) == .threeGP)
        #expect(ContainerSniffer.sniff(head: bytes([0x1A, 0x45, 0xDF, 0xA3], "....matroska")) == .matroska)
        #expect(ContainerSniffer.sniff(head: bytes([0x1A, 0x45, 0xDF, 0xA3], "....webm")) == .webM)
        #expect(ContainerSniffer.sniff(head: bytes([], "RIFF....AVI LIST")) == .avi)
        #expect(ContainerSniffer.sniff(head: bytes([], "RIFF....WAVEfmt ")) == .wav)
        #expect(ContainerSniffer.sniff(head: bytes([], "fLaC")) == .flac)
        #expect(ContainerSniffer.sniff(head: bytes([], "ID3")) == .mp3)
        #expect(ContainerSniffer.sniff(head: bytes([0xFF, 0xFB, 0x90])) == .mp3)
        #expect(ContainerSniffer.sniff(head: bytes([0xFF, 0xF1, 0x50])) == .aac)
        #expect(ContainerSniffer.sniff(head: bytes([], "#EXTM3U\n#EXT-X-VERSION:3")) == .hls)
        #expect(ContainerSniffer.sniff(head: Data([1])) == .unknown)
    }

    @Test func recognisesTransportStreams() {
        var ts = [UInt8](repeating: 0, count: 188 * 6)
        for packet in 0..<6 { ts[packet * 188] = 0x47 }
        #expect(ContainerSniffer.sniff(head: Data(ts)) == .mpegTS)
        var m2ts = [UInt8](repeating: 0, count: 192 * 6)
        for packet in 0..<6 { m2ts[packet * 192 + 4] = 0x47 }
        #expect(ContainerSniffer.sniff(head: Data(m2ts)) == .mpegTS)
    }

    @Test func aWrongExtensionDoesNotMatter() throws {
        let url = FileManager.default.temporaryDirectory.appending(path: "movie-\(UUID()).mp4")
        try bytes([0x1A, 0x45, 0xDF, 0xA3], "matroska").write(to: url)
        defer { try? FileManager.default.removeItem(at: url) }
        #expect(ContainerSniffer.sniff(fileAt: url) == .matroska)
    }
}

@Suite struct EngineChooserTests {
    private let good = AppleCompatibilityReport(isPlayable: true, videoTracks: 1, decodableVideoTracks: 1, audioTracks: 1, decodableAudioTracks: 1)

    @Test func appleFilesUseTheSystemPlayer() {
        let choice = EngineChooser.choose(container: .mp4, isRemote: false, report: good)
        #expect(choice.attempts == [.apple, .universal])
    }

    @Test func foreignContainersUseTheUniversalPlayer() {
        for container in [ContainerFormat.matroska, .webM, .avi, .asf, .flv, .mpegTS, .ogg, .discImage] {
            #expect(EngineChooser.choose(container: container, isRemote: false, report: nil).primary == .universal)
        }
    }

    @Test func aForeignCodecInAnAppleContainerIsCaught() {
        var video = good
        video.decodableVideoTracks = 0
        #expect(EngineChooser.choose(container: .mp4, isRemote: false, report: video).reason == .foreignVideoCodec)
        var audio = good
        audio.audioTracks = 2
        #expect(EngineChooser.choose(container: .quickTime, isRemote: false, report: audio).reason == .foreignAudioCodec)
    }

    @Test func streamsAndProtectedMedia() {
        #expect(EngineChooser.choose(container: .hls, isRemote: true, report: nil).attempts == [.apple, .universal])
        var locked = good
        locked.hasProtectedContent = true
        #expect(EngineChooser.choose(container: .mp4, isRemote: false, report: locked).fallback == nil)
    }
}

@Suite struct FilenameParserTests {
    @Test(arguments: [
        ("The.Grand.Budapest.Hotel.2014.1080p.BluRay.x264-SPARKS.mkv", "The Grand Budapest Hotel", 2014),
        ("Mr. Nobody (2009) [1080p].mp4", "Mr. Nobody", 2009),
        ("1917.2019.2160p.WEB-DL.mkv", "1917", 2019),
        ("Blade.Runner.2049.2017.1080p.BluRay.mkv", "Blade Runner 2049", 2017),
        ("باب الحديد 1958 720p.mkv", "باب الحديد", 1958),
    ]) func movies(name: String, title: String, year: Int) {
        let media = FilenameParser.parse(name)
        #expect(media.title == title)
        #expect(media.year == year)
        #expect(!media.isEpisode)
        #expect(media.looksLikeRelease)
    }

    @Test(arguments: [
        ("Severance.S02E07.Chikhai.Bardo.1080p.WEB-DL.mkv", "Severance", 2, 7),
        ("the office 3x05 initiation.avi", "the office", 3, 5),
        ("Dark Season 1 Episode 10.mp4", "Dark", 1, 10),
        ("التغريبة الفلسطينية الموسم 1 الحلقة ٥.mp4", "التغريبة الفلسطينية", 1, 5),
    ]) func episodes(name: String, title: String, season: Int, episode: Int) {
        let media = FilenameParser.parse(name)
        #expect(media.title == title)
        #expect(media.season == season)
        #expect(media.episode == episode)
    }

    @Test func animeNamesKeepTheirGroup() {
        let media = FilenameParser.parse("[SubsPlease] Frieren - 28 (1080p) [ABCD1234].mkv")
        #expect(media.title == "Frieren")
        #expect(media.episode == 28)
        #expect(media.releaseGroup == "SubsPlease")
    }

    @Test func releaseDetails() {
        let media = FilenameParser.parse("Dune.Part.Two.2024.2160p.WEB-DL.DDP5.1.Atmos.H.265-FLUX.mkv")
        #expect(media.title == "Dune Part Two")
        #expect(media.source == .web)
        #expect(media.resolution == 2160)
        #expect(media.releaseGroup == "FLUX")
        #expect(FilenameParser.parse("Severance.S02E07.Chikhai.Bardo.1080p.WEB-DL.mkv").episodeTitle == "Chikhai Bardo")
    }

    @Test func homeVideosStayVideos() {
        for name in ["IMG_2041.MOV", "Screen Recording 2026-02-01.mp4", "VID_20260101_120000.mp4"] {
            #expect(FilenameParser.parse(name).kind(duration: 6000, hasVideo: true) == .video)
        }
        #expect(FilenameParser.parse("Song.flac").kind(duration: 200, hasVideo: false) == .audio)
        #expect(FilenameParser.parse("Dune.2021.1080p.mkv").kind(duration: 9300, hasVideo: true) == .movie)
    }
}

@Suite struct FingerprintTests {
    private var sample: Data {
        Data((0..<200_000).map { (index: Int) -> UInt8 in
            let value: Int = index * 7 + index / 251
            return UInt8(value & 0xFF)
        })
    }

    @Test func movieHashMatchesAReferenceImplementation() {
        let data = sample
        #expect(FileFingerprint.movieHash(size: 200_000, head: data.prefix(65_536), tail: data.suffix(65_536)) == "e6a76524e3a3495e")
    }

    @Test func fingerprintSurvivesARename() throws {
        let folder = FileManager.default.temporaryDirectory
        let a = folder.appending(path: "\(UUID()).mkv"), b = folder.appending(path: "\(UUID()).mkv")
        try sample.write(to: a)
        try sample.write(to: b)
        defer { [a, b].forEach { try? FileManager.default.removeItem(at: $0) } }
        let first = try FileFingerprint.compute(fileAt: a), second = try FileFingerprint.compute(fileAt: b)
        #expect(first == second)
        #expect(first.movieHash == "e6a76524e3a3495e")
        #expect(first.size == 200_000)
    }
}
