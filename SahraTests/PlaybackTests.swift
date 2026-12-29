import Foundation
import SahraCore
import Testing
@testable import Sahra

/// The real player on real files. Runs one test at a time, since there is one audio session.
@Suite(.serialized) struct PlaybackTests {
    init() async { await WarmUp.done() }

    // MARK: Every format

    nonisolated static let matrix: [(file: String, engine: EngineKind)] = [
        ("mp4-h264-aac.mp4", .apple), ("mov-h264-alac.mov", .apple), ("mov-prores-pcm.mov", .apple),
        ("mkv-h264-aac.mkv", .universal), ("mkv-hevc-ac3-subs.mkv", .universal), ("mkv-h264-dts.mkv", .universal), ("mkv-h264-truehd.mkv", .universal),
        ("mkv-av1-opus.mkv", .universal), ("webm-vp9-opus.webm", .universal), ("avi-mpeg4-mp3.avi", .universal), ("ts-mpeg2-mp2.ts", .universal),
        ("vob-mpeg2-ac3.vob", .universal), ("wmv-wmv2-wmav2.wmv", .universal), ("flv-flv1-mp3.flv", .universal), ("ogv-theora-vorbis.ogv", .universal),
        ("mp3.mp3", .apple), ("flac.flac", .apple), ("m4a-aac.m4a", .apple), ("m4a-alac.m4a", .apple), ("wav.wav", .apple), ("aiff.aiff", .apple),
        ("opus.opus", .universal), ("ogg-vorbis.ogg", .universal),
    ]

    @Test(.timeLimit(.minutes(4)), arguments: matrix) func plays(file: String, engine: EngineKind) async throws {
        report("NOW|\(file)")
        let model = AppModel.temporary()
        let player = model.player
        let item = try await model.add(try Fixture.url(file))
        defer { player.stop() }
        #expect(item.duration > 3, "duration \(item.duration)")
        player.play(item)
        let started = await eventually { player.phase == .playing && player.clock.time > 0.7 || player.phase == .failed }
        let used = player.engineKind?.rawValue ?? "none"
        #expect(started && player.phase == .playing, "phase \(player.phase), failure \(String(describing: player.failure)), time \(player.clock.time)")

        player.pause()
        #expect(await eventually(within: 20) { player.phase == .paused })
        let target = item.duration * 0.55
        player.seek(to: target)
        let landed = await eventually(within: 20) { player.metrics.lastSeek != nil && abs(player.clock.time - target) < 0.6 }
        #expect(landed, "seek landed at \(player.clock.time), wanted \(target)")
        player.resume()
        #expect(await eventually(within: 20) { player.clock.time > target + 0.4 }, "stuck at \(player.clock.time) after seeking")
        if item.kind != .audio { #expect(item.width > 0) }
        report("MATRIX|\(file)|\(item.container.displayName)|\(item.videoCodec ?? "–")|\(item.audioTracks.first?.codec ?? "–")|\(used)|\(started ? "yes" : "no")|\(landed ? "yes" : "no")|\(String(format: "%.2f", player.metrics.timeToFirstFrame ?? -1))|\(String(format: "%.2f", player.metrics.lastSeek ?? -1))")
        // The Simulator has no ProRes decoder, so the film moves on to the other engine there.
        if file != "mov-prores-pcm.mov" { #expect(used == engine.rawValue) }
    }

    /// Which engine an AV1 file in MP4 gets depends on the device, so only the result counts.
    @Test(.timeLimit(.minutes(4))) func playsAV1InMP4WhateverTheHardware() async throws {
        let model = AppModel.temporary()
        let item = try await model.add(try Fixture.url("mp4-av1-aac.mp4"))
        defer { model.player.stop() }
        model.player.play(item)
        #expect(await eventually { model.player.phase == .playing && model.player.clock.time > 0.7 })
        report("MATRIX|mp4-av1-aac.mp4|MP4|AV1|AAC|\(model.player.engineKind?.rawValue ?? "none")|\(model.player.phase == .playing ? "yes" : "no")|–|\(String(format: "%.2f", model.player.metrics.timeToFirstFrame ?? -1))|–")
    }

    /// Jumping around and pressing play at once must never leave a film standing still.
    @Test(.timeLimit(.minutes(4)), arguments: ["mp4-h264-aac.mp4", "mkv-h264-aac.mkv", "mkv-h264-dts.mkv", "mkv-h264-truehd.mkv", "webm-vp9-opus.webm", "avi-mpeg4-mp3.avi"])
    func survivesJumpingAround(file: String) async throws {
        let model = AppModel.temporary()
        let player = model.player
        let item = try await model.add(try Fixture.url(file))
        defer { player.stop() }
        player.play(item)
        #expect(await eventually { player.phase == .playing && player.clock.time > 0.3 })
        var slowest = 0.0
        for (round, part) in [0.6, 0.2, 0.7, 0.4, 0.1, 0.5, 0.3, 0.65].enumerated() {
            let target = item.duration * part
            if round.isMultiple(of: 2) { player.pause() }
            player.seek(to: target)
            // Sometimes play comes while the jump is still under way, sometimes just after it.
            if !round.isMultiple(of: 4) { #expect(await eventually { abs(player.clock.time - target) < 0.6 }) }
            player.resume()
            let began = ContinuousClock.now
            let moved = await eventually(within: 20) { player.phase == .playing && player.clock.time > target + 0.3 && player.clock.time < target + 6 }
            #expect(moved, "round \(round): stuck at \(player.clock.time) after jumping to \(target), \(player.phase)")
            slowest = max(slowest, (ContinuousClock.now - began).seconds)
        }
        report("JUMPS|\(file)|slowest \(String(format: "%.2f", slowest)) s|pushes \(player.metrics.nudges)")
    }

    /// Half an hour in, a film without sound, and slides with one picture a second.
    @Test(.timeLimit(.minutes(4)), arguments: [("long-film.mkv", 756.0), ("silent.mkv", 8.0), ("slides.mkv", 500.0), ("low-rate-sound.mkv", 25.0)])
    func startsInTheMiddleOfUnusualFiles(file: String, position: Double) async throws {
        let model = AppModel.temporary()
        let player = model.player
        let item = try await model.add(try Fixture.url(file))
        defer { player.stop() }
        item.position = position
        player.play(item)
        let began = ContinuousClock.now
        let moved = await eventually(within: 40) { player.phase == .playing && player.clock.time > position + 3 }
        report("RESUME|\(file)|\(moved ? "yes" : "no")|\(String(format: "%.1f", (ContinuousClock.now - began).seconds)) s for 3 s|pushes \(player.metrics.nudges)|stalls \(player.metrics.stalls)")
        #expect(moved, "at \(player.clock.time), \(player.phase)")
        #expect(player.clock.time < position + 8)
    }

    // MARK: Fallback and failure

    @Test(.timeLimit(.minutes(4))) func fallsBackToTheOtherEngine() async throws {
        let model = AppModel.temporary()
        let item = try await model.add(try Fixture.url("mkv-h264-aac.mkv"))
        defer { model.player.stop() }
        // Pretend the system player worked before: it is tried first and has to give way.
        item.provenEngine = .apple
        item.position = 5
        model.player.play(item)
        #expect(await eventually(within: 60) { model.player.phase == .playing && model.player.clock.time > 5.3 })
        #expect(model.player.engineKind == .universal)
        #expect(item.provenEngine == .universal)
    }

    @Test(.timeLimit(.minutes(4))) func aBrokenFileFailsCalmly() async throws {
        let model = AppModel.temporary()
        let item = try await model.add(try Fixture.url("broken.mp4"))
        defer { model.player.stop() }
        model.player.play(item)
        #expect(await eventually(within: 60) { model.player.phase == .failed })
        #expect(model.player.failure == .unsupported)
    }

    @Test(.timeLimit(.minutes(4))) func aMissingFileSaysSo() async throws {
        let model = AppModel.temporary()
        let url = try Fixture.copy("mp4-h264-aac.mp4")
        let item = try await model.add(url)
        try FileManager.default.removeItem(at: url)
        model.player.play(item)
        #expect(await eventually { model.player.phase == .failed })
        #expect(model.player.failure == .missingFile)
        #expect(item.isMissing)
        model.player.stop()

        // Showing where it went brings it back.
        await model.library.relocate(item, to: try Fixture.url("mp4-h264-aac.mp4"))
        model.player.play(item)
        #expect(await eventually { model.player.phase == .playing })
        model.player.stop()
    }

    // MARK: Position, queue, loop

    @Test(.timeLimit(.minutes(4)), arguments: ["mp4-h264-aac.mp4", "mkv-h264-aac.mkv"]) func resumesWhereItStopped(file: String) async throws {
        let model = AppModel.temporary()
        let item = try await model.add(try Fixture.url(file))
        model.player.play(item)
        #expect(await eventually { model.player.phase == .playing })
        model.player.seek(to: 6)
        #expect(await eventually { model.player.clock.time >= 6.2 })
        model.player.stop()
        #expect(item.position >= 6 && item.position < 9, "saved \(item.position)")
        #expect(item.isInProgress)

        let saved = item.position
        model.player.play(item)
        #expect(await eventually { model.player.phase == .playing && model.player.clock.time > saved + 0.2 })
        #expect(model.player.clock.time < saved + 3)
        model.player.stop()
    }

    @Test(.timeLimit(.minutes(4))) func theQueueMovesOn() async throws {
        let model = AppModel.temporary()
        let first = try await model.add(try Fixture.url("m4a-aac.m4a")), second = try await model.add(try Fixture.url("opus.opus"))
        defer { model.player.stop() }
        model.player.play(first, among: [first, second])
        #expect(await eventually { model.player.phase == .playing })
        model.player.seek(to: first.duration - 0.8)
        #expect(await eventually { model.player.item?.id == second.id && model.player.phase == .playing && model.player.clock.time > 0.4 })
        #expect(first.isWatched)
    }

    @Test(.timeLimit(.minutes(4)), arguments: ["mp4-h264-aac.mp4", "mkv-h264-aac.mkv"]) func canGoBackAfterTheEnd(file: String) async throws {
        let model = AppModel.temporary()
        let player = model.player
        let item = try await model.add(try Fixture.url(file))
        defer { player.stop() }
        player.play(item)
        #expect(await eventually { player.phase == .playing })
        player.seek(to: item.duration - 0.7)
        #expect(await eventually { player.phase == .ended })
        #expect(item.isWatched)
        player.seek(to: 3)
        #expect(await eventually { player.phase == .playing && player.clock.time > 3.3 && player.clock.time < 7 }, "phase \(player.phase) at \(player.clock.time)")
    }

    @Test(.timeLimit(.minutes(4))) func repeatsBetweenTwoPoints() async throws {
        let model = AppModel.temporary()
        let item = try await model.add(try Fixture.url("mp4-h264-aac.mp4"))
        defer { model.player.stop() }
        model.player.play(item)
        #expect(await eventually { model.player.phase == .playing && model.player.clock.time > 0.3 })
        model.player.markLoop()
        #expect(await eventually { model.player.clock.time > 1.6 })
        model.player.markLoop()
        #expect(model.player.loop.isComplete)
        var jumpedBack = false
        var last = model.player.clock.time
        #expect(await eventually(within: 6) {
            if model.player.clock.time < last - 0.5 { jumpedBack = true }
            last = model.player.clock.time
            return jumpedBack
        })
    }

    @Test(.timeLimit(.minutes(4)), arguments: ["mp4-h264-aac.mp4", "mkv-h264-aac.mkv"]) func speedAndFrameSteps(file: String) async throws {
        let model = AppModel.temporary()
        let player = model.player
        let item = try await model.add(try Fixture.url(file))
        defer { player.stop() }
        player.play(item)
        #expect(await eventually { player.phase == .playing && player.clock.time > 0.3 })
        player.setSpeed(2)
        let from = player.clock.time, began = ContinuousClock.now
        #expect(await eventually { player.clock.time > from + 3 })
        let taken = (ContinuousClock.now - began).seconds
        #expect(taken < 2.7, "three seconds of video took \(taken) s at double speed")
        player.pause()
        #expect(await eventually(within: 4) { player.phase == .paused })
        let before = player.clock.time
        player.stepFrame(1)
        #expect(await eventually(within: 4) { player.clock.time > before + 0.02 && player.clock.time < before + 0.2 })
        player.setSpeed(1)
    }

    // MARK: Tracks

    @Test(.timeLimit(.minutes(4))) func switchesAudioTracks() async throws {
        let model = AppModel.temporary()
        let player = model.player
        let item = try await model.add(try Fixture.url("mkv-hevc-ac3-subs.mkv"))
        defer { player.stop() }
        player.play(item)
        #expect(await eventually { player.phase == .playing && player.audioTracks.count == 2 })
        #expect(player.audioTracks.map { $0.language.map(LanguageTag.base) } == ["en", "fr"])
        let french = try #require(player.audioTracks.last)
        let before = player.clock.time
        player.selectAudioTrack(french)
        #expect(await eventually { player.selectedAudioTrack == french.id && player.phase == .playing && player.clock.time > before + 0.8 })
        #expect(player.clock.time < before + 8)
    }

    // MARK: Streams

    @Test(.timeLimit(.minutes(4)), arguments: [("mp4-h264-aac.mp4", EngineKind.apple), ("mkv-h264-aac.mkv", .universal), ("hls/index.m3u8", .apple)])
    func playsFromAServer(path: String, engine: EngineKind) async throws {
        let server = try await MediaServer(root: try Fixture.url("mp4-h264-aac.mp4").deletingLastPathComponent())
        let model = AppModel.temporary()
        defer { model.player.stop() }
        let item = try model.library.addLink(server.address(path).absoluteString)
        model.player.play(item)
        let played = await eventually(within: 60) { model.player.phase == .playing && model.player.clock.time > 1 || model.player.phase == .failed }
        #expect(played && model.player.phase == .playing, "failure \(String(describing: model.player.failure))")
        #expect(model.player.engineKind == engine)
        report("MATRIX|http: \(path)|stream|–|–|\(model.player.engineKind?.rawValue ?? "none")|\(model.player.phase == .playing ? "yes" : "no")|–|\(String(format: "%.2f", model.player.metrics.timeToFirstFrame ?? -1))|–")
    }

    @Test(.timeLimit(.minutes(4))) func aDeadServerIsReported() async throws {
        let model = AppModel.temporary()
        defer { model.player.stop() }
        let item = try model.library.addLink("http://127.0.0.1:9/film.mp4")
        model.player.play(item)
        #expect(await eventually(within: 60) { model.player.phase == .failed })
        #expect([.serverProblem, .offline, .unsupported].contains(model.player.failure))
    }
}
