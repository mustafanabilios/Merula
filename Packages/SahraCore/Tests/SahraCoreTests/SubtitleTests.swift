import Foundation
import Testing
@testable import SahraCore

@Suite struct SubtitleParserTests {
    private func parse(_ text: String) throws -> [Caption] { try SubtitleParser.parse(Data(text.utf8)).captions }

    @Test func subRip() throws {
        let captions = try parse("""
        1
        00:00:01,000 --> 00:00:03,500
        <i>Hello</i> there
        second line

        2
        00:00:04,000 --> 00:00:05,000
        {\\an8}Up here

        3
        00:01:00,000 --> 00:01:02,000
        2049
        """)
        #expect(captions.count == 3)
        #expect(captions[0].start == 1 && captions[0].end == 3.5)
        #expect(captions[0].text == "Hello there\nsecond line")
        #expect(captions[0].runs[0].italic && !captions[0].runs[1].italic)
        #expect(captions[1].placement?.alignment == 8)
        // A caption that is only a number is dialogue, not a counter.
        #expect(captions[2].text == "2049")
    }

    @Test func subRipWithoutBlankLinesOrCounters() throws {
        let captions = try parse("00:00:01.0 --> 00:00:02.0\nOne\n00:00:03,000 --> 00:00:04,000\nTwo")
        #expect(captions.map(\.text) == ["One", "Two"])
    }

    @Test func fontColours() throws {
        let captions = try parse("1\n00:00:01,000 --> 00:00:02,000\n<font color=\"#ffcc00\">Gold</font> & <b>bold</b> 1 < 2")
        #expect(captions[0].runs[0].color == CaptionColor(red: 255, green: 204, blue: 0))
        #expect(captions[0].text == "Gold & bold 1 < 2")
    }

    @Test func webVTT() throws {
        let captions = try parse("""
        WEBVTT

        NOTE a comment

        intro
        00:01.000 --> 00:03.000 line:10% align:center
        <v Layla>Look &amp; listen</v>

        01:00:04.000 --> 01:00:05.000
        Late
        """)
        #expect(captions.count == 2)
        #expect(captions[0].text == "Look & listen")
        #expect(captions[0].placement?.alignment == 8)
        #expect(captions[1].start == 3604)
    }

    @Test func advancedSubStation() throws {
        let captions = try parse("""
        [Script Info]
        PlayResX: 1920
        PlayResY: 1080

        [V4+ Styles]
        Format: Name, Fontname, Fontsize, PrimaryColour, Bold, Italic, Underline, StrikeOut, Alignment
        Style: Default,Arial,60,&H00FFFFFF,0,0,0,0,2
        Style: Sign,Arial,90,&H0000FFFF,-1,0,0,0,8

        [Events]
        Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text
        Dialogue: 0,0:00:01.00,0:00:03.00,Default,,0,0,0,,Hello, {\\i1}world{\\i0}\\Nagain
        Dialogue: 0,0:00:01.50,0:00:02.50,Default,,0,0,0,,Bye
        Dialogue: 0,0:00:02.00,0:00:04.00,Sign,,0,0,0,,{\\pos(960,108)\\bord3\\fscx90}EXIT
        Dialogue: 0,0:00:02.00,0:00:04.00,Sign,,0,0,0,,{\\p1}m 0 0 l 100 0{\\p0}
        """)
        #expect(captions.count == 3)
        #expect(captions[0].text == "Hello, world\nagain")
        #expect(captions[0].runs[1].italic)
        #expect(captions[0].placement == nil)
        let sign = captions[2]
        #expect(sign.placement?.alignment == 8)
        #expect(sign.placement?.x == 0.5 && sign.placement?.y == 0.1)
        #expect(sign.runs[0].bold && sign.runs[0].scale == 1.5)
        #expect(sign.runs[0].color == CaptionColor(red: 255, green: 255, blue: 0))
    }

    @Test func timedText() throws {
        let captions = try parse("""
        <?xml version="1.0"?><tt xmlns="http://www.w3.org/ns/ttml" xmlns:tts="http://www.w3.org/ns/ttml#styling"><body><div>
        <p begin="00:00:01.000" end="2.5s">First<br/><span tts:fontStyle="italic">line</span></p>
        <p begin="3s" dur="500ms">Second</p></div></body></tt>
        """)
        #expect(captions.count == 2)
        #expect(captions[0].text == "First\nline")
        #expect(captions[0].runs.last?.italic == true)
        #expect(captions[1].end == 3.5)
    }

    @Test func microDVD() throws {
        let captions = try parse("{1}{1}25.000\n{25}{75}One|two\n{100}{150}{y:i}Three")
        #expect(captions.count == 2)
        #expect(captions[0].start == 1 && captions[0].end == 3)
        #expect(captions[0].text == "One\ntwo")
        #expect(captions[1].runs[0].italic)
    }

    @Test func rubbishIsRefused() {
        #expect(throws: SubtitleParserError.unknownFormat) { try SubtitleParser.parse(Data("<html>Not found</html>".utf8)) }
        #expect(throws: (any Error).self) { try SubtitleParser.parse(Data()) }
    }
}

@Suite struct SubtitleTextTests {
    @Test(arguments: [Optional("ar"), nil]) func oldArabicFiles(language: String?) throws {
        let data = try #require(Data(base64Encoded: "MQowMDowMDowMSwwMDAgLS0+IDAwOjAwOjAzLDAwMArj0c3Ix6Egw+3kIN/kyr8g4eMgw9HfIOPk0CDS4+Qg2Obt4Qo="))
        let captions = try SubtitleParser.parse(data, language: language).captions
        #expect(captions[0].text == "مرحبا، أين كنت؟ لم أرك منذ زمن طويل")
    }

    @Test func unicodeVariants() throws {
        let text = "1\n00:00:01,000 --> 00:00:02,000\nسهرة é"
        for encoding in [String.Encoding.utf8, .utf16LittleEndian, .utf16BigEndian] {
            let data = try #require(text.data(using: encoding))
            #expect(SubtitleText.decode(data) == text)
        }
    }

    @Test func westernFilesAreNotReadAsArabic() throws {
        let text = "Où est passé le café ? Il était déjà là, près de la fenêtre."
        let data = try #require(text.data(using: .windowsCP1252))
        #expect(SubtitleText.decode(data, language: "fr") == text)
        #expect(SubtitleText.decode(data) == text)
    }

    @Test func languageTags() {
        #expect(LanguageTag.base("ara") == "ar")
        #expect(LanguageTag.base("en-US") == "en")
        #expect(LanguageTag.base("Arabic") == "ar")
        #expect(LanguageTag.matches("fre", "fr-CA"))
        #expect(!LanguageTag.matches(nil, "ar"))
        #expect(!LanguageTag.isKnown("forced"))
    }

    @Test func direction() {
        #expect(TextDirection.isRightToLeft("- مرحبا"))
        #expect(!TextDirection.isRightToLeft("Hello مرحبا"))
    }
}

@Suite struct CaptionTimelineTests {
    private let timeline = CaptionTimeline([
        Caption(id: 0, start: 1, end: 3, runs: [CaptionRun("a")]),
        Caption(id: 1, start: 2, end: 10, runs: [CaptionRun("b")]),
        Caption(id: 2, start: 9, end: 11, runs: [CaptionRun("c")]),
    ])

    @Test func findsOverlappingCaptions() {
        #expect(timeline.active(at: 0.5).isEmpty)
        #expect(timeline.active(at: 2.5).map(\.id) == [0, 1])
        #expect(timeline.active(at: 9.5).map(\.id) == [1, 2])
        #expect(timeline.active(at: 11).isEmpty)
    }

    @Test func offsetMovesCaptionsLater() {
        #expect(timeline.active(at: 1.5, offset: 1).isEmpty)
        #expect(timeline.active(at: 2.5, offset: 1).map(\.id) == [0])
        #expect(timeline.active(at: 0.5, offset: -1).map(\.id) == [0])
    }
}

@Suite struct ZipReaderTests {
    @Test func readsDeflatedAndStoredEntries() throws {
        let zip = try ZipReader(try #require(Data(base64Encoded: "UEsDBBQAAAAIAJRmnV3UjEsYWAAAAIgCAAASAAAAU2hvdy5TMDFFMDIuYXIuc3J0M+TlMjCwAiFDHQMDAwVdXTsFqIAxSICX6/HFsyeOK5y4r3D3rcLxh5efXjzJy8XLZQTXZ4Kuz0zHFKTPJtPu/tu7CmePP7y/30Y/046Xy3DUrlG7cNgFAFBLAwQUAAAAAACUZp1dC/lDVgYAAAAGAAAACgAAAHJlYWRtZS50eHRzdG9yZWRQSwECFAMUAAAACACUZp1d1IxLGFgAAACIAgAAEgAAAAAAAAAAAAAAgAEAAAAAU2hvdy5TMDFFMDIuYXIuc3J0UEsBAhQDFAAAAAAAlGadXQv5Q1YGAAAABgAAAAoAAAAAAAAAAAAAAIABiAAAAHJlYWRtZS50eHRQSwUGAAAAAAIAAgB4AAAAtgAAAAAA")))
        #expect(zip.entries.map(\.name) == ["Show.S01E02.ar.srt", "readme.txt"])
        let captions = try SubtitleParser.parse(try zip.contents(of: zip.entries[0]), language: "ar").captions
        #expect(captions[0].text == "مرحبا بك في السهرة")
        #expect(try zip.contents(of: zip.entries[1]) == Data("stored".utf8))
    }

    @Test func refusesOtherFiles() {
        #expect(throws: ZipReader.ZipError.self) { try ZipReader(Data("<html></html> not a zip at all".utf8)) }
    }
}

@Suite struct SubtitleMatcherTests {
    private let movie = FilenameParser.parse("Dune.Part.Two.2024.1080p.WEB-DL.H.264-FLUX.mkv")

    private func candidate(_ release: String, _ language: String = "ar", hash: Bool = false, machine: Bool = false) -> SubtitleCandidate {
        SubtitleCandidate(provider: "test", reference: release + language, language: language, releaseName: release, downloads: 500,
                          isHashMatch: hash, isMachineTranslated: machine)
    }

    @Test func theSameReleaseWins() {
        let ranked = SubtitleMatcher.rank([candidate("Dune.Part.Two.2024.1080p.BluRay.x264-ABC"), candidate("Dune.Part.Two.2024.WEB-DL-FLUX")],
                                          for: movie, languages: ["ar"])
        #expect(ranked[0].candidate.releaseName.contains("FLUX"))
        #expect(ranked[0].isReliable)
    }

    @Test func theFirstLanguageWinsOverABetterScore() {
        let ranked = SubtitleMatcher.rank([candidate("Dune.Part.Two.2024.WEB-DL-FLUX", "en", hash: true), candidate("Dune.Part.Two.2024.WEB")],
                                          for: movie, languages: ["ar", "en"])
        #expect(SubtitleMatcher.automaticChoice(ranked, languages: ["ar", "en"])?.candidate.language == "ar")
    }

    @Test func fallsBackToTheSecondLanguage() {
        let ranked = SubtitleMatcher.rank([candidate("Dune.1984.DVDRip"), candidate("Dune.Part.Two.2024.WEB", "en")], for: movie, languages: ["ar", "en"])
        #expect(SubtitleMatcher.automaticChoice(ranked, languages: ["ar", "en"])?.candidate.language == "en")
    }

    @Test func wrongTitlesAndMachineTranslationsAreNeverAutomatic() {
        let ranked = SubtitleMatcher.rank([candidate("Oppenheimer.2023.1080p.WEB-DL"), candidate("Dune.Part.Two.2024.WEB-DL-FLUX", machine: true)],
                                          for: movie, languages: ["ar"])
        #expect(SubtitleMatcher.automaticChoice(ranked, languages: ["ar"]) == nil)
    }

    @Test func theRightFilmFromAnotherCutIsBetterThanNothing() {
        let ranked = SubtitleMatcher.rank([candidate("Dune.Part.Two.2024.BluRay.x264-ABC")], for: movie, framesPerSecond: 24, languages: ["ar"])
        #expect(SubtitleMatcher.automaticChoice(ranked, languages: ["ar"]) != nil)
    }

    @Test func aFileWithoutAYearIsSafeOnlyWhenTheNameIsUnique() {
        let film = FilenameParser.parse("Caravan.mp4")
        let one = SubtitleMatcher.rank([candidate("Caravan.2023.WEB-DL-ABC"), candidate("Caravan.2023.BluRay"), candidate("Night.Caravan.1987.DVDRip")], for: film, languages: ["ar"])
        #expect(SubtitleMatcher.automaticChoice(one, languages: ["ar"])?.candidate.releaseName.hasPrefix("Caravan.2023") == true)
        let two = SubtitleMatcher.rank([candidate("Caravan.2023.WEB-DL-ABC"), candidate("Caravan.1971.DVDRip")], for: film, languages: ["ar"])
        #expect(SubtitleMatcher.automaticChoice(two, languages: ["ar"]) == nil)
    }

    @Test func theWrongEpisodeIsDropped() {
        let show = FilenameParser.parse("Severance.S02E07.1080p.WEB-DL.mkv")
        let ranked = SubtitleMatcher.rank([candidate("Severance.S02E06.WEB"), candidate("Severance.S01E07.WEB"), candidate("Severance.S02E07.WEB")],
                                          for: show, languages: ["ar"])
        #expect(ranked.count == 1)
        #expect(ranked[0].isReliable)
    }

    @Test func sidecars() {
        let video = URL(filePath: "/v/Movie.2020.mkv")
        let names = ["Movie.2020.srt", "Movie.2020.ar.srt", "Movie.2020.eng.forced.ass", "Movie.2020 2.srt", "Other.srt", "Movie.2020.nfo"]
        let matches = SidecarMatcher.matches(for: video, among: names.map { URL(filePath: "/v/" + $0) })
        #expect(matches.count == 3)
        #expect(matches.first { $0.language == "ar" } != nil)
        #expect(matches.first { $0.isForced }?.language == "en")
        let episode = SidecarMatcher.matches(for: URL(filePath: "/v/Show.S01E03.1080p.mkv"), among: [URL(filePath: "/v/show 1x03 arabic.srt"), URL(filePath: "/v/show 1x04 arabic.srt")])
        #expect(episode.map(\.language) == ["ar"])
    }
}
