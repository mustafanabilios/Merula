import Foundation
import Testing
@testable import SahraCore

@Suite struct PlayerPhaseTests {
    @Test func signalsReduceToOnePhase() {
        var signals = EngineSignals()
        #expect(signals.phase == .loading)
        signals.isLoaded = true
        #expect(signals.phase == .paused)
        signals.wantsPlayback = true
        #expect(signals.phase == .playing)
        signals.isStalled = true
        #expect(signals.phase == .buffering)
        signals.hasEnded = true
        #expect(signals.phase == .ended)
        signals.hasFailed = true
        #expect(signals.phase == .failed)
    }
}

@Suite struct ResumePolicyTests {
    @Test func resumesWhereItStopped() {
        #expect(ResumePolicy.start(position: 1200, duration: 6000, sinceLastPlayed: 60) == 1200)
        #expect(ResumePolicy.start(position: 1200, duration: 6000, sinceLastPlayed: 90_000) == 1195)
        #expect(ResumePolicy.start(position: 3, duration: 6000, sinceLastPlayed: nil) == 0)
    }

    @Test func finishedTitlesStartOver() {
        #expect(ResumePolicy.isFinished(position: 5750, duration: 6000))
        #expect(ResumePolicy.start(position: 5750, duration: 6000, sinceLastPlayed: nil) == 0)
        #expect(!ResumePolicy.isFinished(position: 100, duration: 0))
    }
}

@Suite struct PlayQueueTests {
    private let ids = (0..<4).map { _ in UUID() }

    @Test func movesForwardAndBack() {
        var queue = PlayQueue(ids, startingAt: ids[1])
        #expect(queue.advance(automatically: true) == ids[2])
        #expect(queue.advance(automatically: true) == ids[3])
        #expect(queue.advance(automatically: true) == nil)
        #expect(queue.goBack() == ids[2])
    }

    @Test func repeatModes() {
        var queue = PlayQueue(ids, startingAt: ids[3])
        queue.repeatMode = .all
        #expect(queue.following(automatically: true) == ids[0])
        queue.repeatMode = .one
        #expect(queue.following(automatically: true) == ids[3])
        #expect(queue.following(automatically: false) == nil)
    }

    @Test func shuffleKeepsTheCurrentItemAndCanBeUndone() {
        var queue = PlayQueue(ids, startingAt: ids[2])
        queue.setShuffled(true)
        #expect(queue.current == ids[2])
        #expect(Set(queue.items) == Set(ids))
        queue.setShuffled(false)
        #expect(queue.items == ids)
        #expect(queue.current == ids[2])
    }

    @Test func editing() {
        var queue = PlayQueue(ids, startingAt: ids[0])
        queue.playNext(ids[3])
        #expect(Array(queue.upcoming) == [ids[3], ids[1], ids[2]])
        queue.moveUpcoming(from: IndexSet(integer: 0), to: 3)
        #expect(Array(queue.upcoming) == [ids[1], ids[2], ids[3]])
        queue.remove(ids[2])
        #expect(Array(queue.upcoming) == [ids[1], ids[3]])
        queue.remove(ids[0])
        #expect(queue.current == ids[0])
    }
}

@Suite struct GestureTests {
    private let size = (width: 800.0, height: 400.0)
    private let edge = (top: 40.0, bottom: 40.0, side: 20.0)

    @Test func dragsAreToldApart() {
        #expect(PlayerGestures.drag(start: (400, 200), translation: (60, 5), size: size, edge: edge) == .seek)
        #expect(PlayerGestures.drag(start: (100, 200), translation: (3, -50), size: size, edge: edge) == .brightness)
        #expect(PlayerGestures.drag(start: (700, 200), translation: (3, -50), size: size, edge: edge) == .volume)
        #expect(PlayerGestures.drag(start: (400, 200), translation: (5, 3), size: size, edge: edge) == nil)
        #expect(PlayerGestures.drag(start: (400, 200), translation: (30, 30), size: size, edge: edge) == nil)
        // Control Center and the Home indicator keep their edges.
        #expect(PlayerGestures.drag(start: (400, 10), translation: (0, 80), size: size, edge: edge) == nil)
        #expect(PlayerGestures.drag(start: (400, 390), translation: (0, -80), size: size, edge: edge) == nil)
    }

    @Test func seekDistanceGrowsWithTheDrag() {
        let short = PlayerGestures.seekOffset(translation: 40, width: 800, duration: 7200, sensitivity: 1)
        let long = PlayerGestures.seekOffset(translation: 800, width: 800, duration: 7200, sensitivity: 1)
        #expect(short > 0 && short < 20)
        #expect(long == 864)
        #expect(PlayerGestures.seekOffset(translation: -800, width: 800, duration: 7200, sensitivity: 1) == -864)
        #expect(PlayerGestures.seekOffset(translation: 40, width: 800, duration: 0, sensitivity: 1) == 0)
    }

    @Test func zones() {
        #expect(PlayerGestures.zone(x: 100, width: 800) == .leading)
        #expect(PlayerGestures.zone(x: 400, width: 800) == .center)
        #expect(PlayerGestures.zone(x: 700, width: 800) == .trailing)
        // One tap where the play button sits, on a phone held sideways, on iPad, and beside the fold of an open iPhone Duo.
        #expect(PlayerGestures.isMiddle(x: 420, y: 195, width: 844, height: 390))
        #expect(!PlayerGestures.isMiddle(x: 420, y: 90, width: 844, height: 390))
        #expect(!PlayerGestures.isMiddle(x: 540, y: 195, width: 844, height: 390))
        #expect(PlayerGestures.isMiddle(x: 660, y: 470, width: 1194, height: 834, shift: 0))
        #expect(!PlayerGestures.isMiddle(x: 400, y: 300, width: 800, height: 600, shift: 210))
        #expect(PlayerGestures.isMiddle(x: 610, y: 300, width: 800, height: 600, shift: 210))
    }
}

@Suite struct LoopRangeTests {
    @Test func oneButtonWalksThroughTheSteps() {
        var loop = LoopRange()
        loop.mark(at: 10)
        #expect(loop.start == 10 && !loop.isComplete)
        loop.mark(at: 20)
        #expect(loop.isComplete)
        #expect(loop.jump(at: 15) == nil)
        #expect(loop.jump(at: 20.1) == 10)
        loop.mark(at: 15)
        #expect(loop == LoopRange())
    }
}

@Suite struct TimeTextTests {
    @Test func formats() {
        #expect(TimeText.clock(65) == "1:05")
        #expect(TimeText.clock(3725) == "1:02:05")
        #expect(TimeText.clock(65, reference: 7200) == "0:01:05")
        #expect(TimeText.clock(.nan) == "–:––")
        #expect(TimeText.signed(-35) == "−0:35")
    }
}
