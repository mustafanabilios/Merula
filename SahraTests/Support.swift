import Foundation
import Network
import SahraCore
import Testing
@testable import Sahra

enum Fixture {
    static func url(_ name: String) throws -> URL {
        let bundle = Bundle(for: Token.self)
        let folder = try #require(bundle.url(forResource: "Fixtures", withExtension: nil))
        let url = folder.appending(path: name)
        try #require(FileManager.default.fileExists(atPath: url.path), "Missing fixture \(name)")
        return url
    }

    /// A private copy, for tests that rename, delete or add files beside it.
    static func copy(_ name: String, as newName: String? = nil) throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let target = folder.appending(path: newName ?? name)
        try FileManager.default.copyItem(at: url(name), to: target)
        return target
    }

    private final class Token {}
}

/// Waits for something to become true, checking often.
@discardableResult
func eventually(within seconds: Double = 45, _ condition: () -> Bool) async -> Bool {
    let deadline = ContinuousClock.now + .seconds(seconds)
    while ContinuousClock.now < deadline {
        if condition() { return true }
        try? await Task.sleep(for: .milliseconds(30))
    }
    return condition()
}

extension AppModel {
    /// A model with an empty library that nothing else can see.
    static func temporary(service: SubtitleService = SubtitleService(providers: [])) -> AppModel {
        let model = AppModel(inMemory: true, subtitleService: service)
        model.preferences.subtitles.knowsAboutOnline = true
        return model
    }

    func add(_ url: URL) async throws -> MediaItem {
        let item = try #require(await library.add([url]).first)
        await library.waitForInspection()
        return item
    }
}

/// Serves the fixtures over HTTP with byte ranges, like a small media server at home.
final class MediaServer: @unchecked Sendable {
    private let listener: NWListener
    private let root: URL
    private let queue = DispatchQueue(label: "media-server")
    let port: UInt16

    nonisolated init(root: URL) async throws {
        self.root = root
        listener = try NWListener(using: .tcp, on: .any)
        let listener = listener
        port = try await withCheckedThrowingContinuation { continuation in
            listener.stateUpdateHandler = { state in
                switch state {
                case .ready:
                    listener.stateUpdateHandler = nil
                    continuation.resume(returning: listener.port?.rawValue ?? 0)
                case .failed(let error):
                    listener.stateUpdateHandler = nil
                    continuation.resume(throwing: error)
                default: break
                }
            }
            listener.newConnectionHandler = { $0.cancel() }
            listener.start(queue: DispatchQueue(label: "media-server-listener"))
        }
        listener.newConnectionHandler = { [weak self] in self?.accept($0) }
    }

    deinit { listener.cancel() }

    nonisolated func address(_ path: String) -> URL { URL(string: "http://127.0.0.1:\(port)/\(path)")! }

    private nonisolated func accept(_ connection: NWConnection) {
        connection.start(queue: queue)
        receive(connection, Data())
    }

    private nonisolated func receive(_ connection: NWConnection, _ buffer: Data) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 16_384) { [self] data, _, done, error in
            var buffer = buffer
            if let data { buffer.append(data) }
            if let end = buffer.range(of: Data("\r\n\r\n".utf8)) {
                respond(connection, String(decoding: buffer[..<end.lowerBound], as: UTF8.self))
                receive(connection, Data(buffer[end.upperBound...]))
            } else if !done, error == nil { receive(connection, buffer) } else { connection.cancel() }
        }
    }

    private nonisolated func respond(_ connection: NWConnection, _ request: String) {
        let lines = request.components(separatedBy: "\r\n")
        let parts = lines[0].split(separator: " ")
        let path = parts.count > 1 ? String(parts[1].dropFirst()).removingPercentEncoding ?? "" : ""
        guard let data = try? Data(contentsOf: root.appending(path: path)) else {
            return connection.send(content: Data("HTTP/1.1 404 Not Found\r\nContent-Length: 0\r\n\r\n".utf8), completion: .idempotent)
        }
        let type = ["m3u8": "application/vnd.apple.mpegurl", "ts": "video/mp2t", "mp4": "video/mp4", "mkv": "video/x-matroska"][(path as NSString).pathExtension] ?? "application/octet-stream"
        var body = data, status = "200 OK", extra = ""
        if let line = lines.first(where: { $0.lowercased().hasPrefix("range:") }), let range = line.split(separator: "=").last {
            let ends = range.split(separator: "-", omittingEmptySubsequences: false).map { Int($0.trimmingCharacters(in: .whitespaces)) }
            // "-500" asks for the last 500 bytes.
            let isTail = ends.first.flatMap { $0 } == nil, last = ends.last.flatMap { $0 }
            let from = isTail ? max(0, data.count - (last ?? data.count)) : min(ends[0] ?? 0, data.count - 1)
            let to = isTail ? data.count - 1 : min(last ?? data.count - 1, data.count - 1)
            body = data.subdata(in: from..<(to + 1))
            status = "206 Partial Content"
            extra = "Content-Range: bytes \(from)-\(to)/\(data.count)\r\n"
        }
        let head = "HTTP/1.1 \(status)\r\nContent-Type: \(type)\r\nAccept-Ranges: bytes\r\n\(extra)Content-Length: \(body.count)\r\nConnection: keep-alive\r\n\r\n"
        connection.send(content: Data(head.utf8) + (parts.first == "HEAD" ? Data() : body), completion: .idempotent)
    }
}

/// A Simulator that just started needs up to half a minute for its first film. That says nothing about the app, so it happens once, before
/// anything is measured.
enum WarmUp {
    private static let once: Task<Void, Never> = Task { @MainActor in
        let model = AppModel.temporary()
        guard let item = try? await model.add(try Fixture.url("mp4-h264-aac.mp4")) else { return }
        model.player.play(item)
        await eventually(within: 90) { model.player.clock.time > 0.3 || model.player.phase == .failed }
        model.player.stop()
    }

    static func done() async { await once.value }
}

/// Prints a line of the results table at once, so that a crash right after it does not lose it.
nonisolated func report(_ line: String) {
    print(line)
    fflush(stdout)
}
