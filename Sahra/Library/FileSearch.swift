import Foundation
import Observation
import SahraCore
import UIKit

/// Folders the search may look into besides the library. Apple lets no app see all of Files, only the folders a person hands over, so that
/// is asked for once. What lies in them is found by its name and joins the library only when somebody opens it.
@Observable
final class FileSearch {
    nonisolated struct Place: Codable, Identifiable, Equatable, Sendable {
        var id = UUID()
        var name: String
        /// Tells two folders called Downloads apart.
        var path: String
        var bookmark: Data
    }

    nonisolated struct Hit: Identifiable, Equatable, Sendable {
        let url: URL
        let place: UUID
        /// Where it lies, for people: "iCloud Drive › Films".
        let folder: String
        let size: Int64
        /// What the search compares, prepared once.
        let words: String
        var id: URL { url }
        var name: String { url.lastPathComponent }
    }

    private(set) var places: [Place]
    private(set) var isReading = false
    private var files: [UUID: [Hit]] = [:]
    @ObservationIgnored private var readAt = Date.distantPast
    @ObservationIgnored private let store: UserDefaults
    private nonisolated static let key = "search.places"

    init(store: UserDefaults = .standard) {
        self.store = store
        places = store.data(forKey: Self.key).flatMap { try? JSONDecoder().decode([Place].self, from: $0) } ?? []
    }

    /// - Returns: false when iOS would not let Merula come back to the folder.
    @discardableResult
    func add(_ folder: URL) async -> Bool {
        let scope = folder.startAccessingSecurityScopedResource() ? folder : nil
        defer { scope?.stopAccessingSecurityScopedResource() }
        guard let bookmark = try? FileLocator.bookmark(for: folder) else { return false }
        let path = folder.standardizedFileURL.path
        // Handed over once more: the new permission replaces the old one.
        if let index = places.firstIndex(where: { $0.path == path }) { places[index].bookmark = bookmark } else { places.append(Place(name: Self.name(of: folder), path: path, bookmark: bookmark)) }
        save()
        await read()
        return true
    }

    /// The two folders at the top have names that nobody has ever seen.
    private static func name(of folder: URL) -> String {
        switch folder.lastPathComponent {
        case "com~apple~CloudDocs": "iCloud Drive"
        case "File Provider Storage": UIDevice.current.localizedModel
        default: (try? folder.resourceValues(forKeys: [.localizedNameKey]).localizedName) ?? folder.lastPathComponent
        }
    }

    func remove(_ place: Place) {
        places.removeAll { $0.id == place.id }
        files[place.id] = nil
        save()
    }

    private func save() { if let data = try? JSONEncoder().encode(places) { store.set(data, forKey: Self.key) } }

    /// Looks again when the last look was a while ago.
    func refresh() async {
        guard !places.isEmpty, !isReading, Date().timeIntervalSince(readAt) > 30 else { return }
        await read()
    }

    private func read() async {
        isReading = true
        for place in places {
            // A drive that is away keeps what was found last time.
            if let found = await Self.list(place), places.contains(where: { $0.id == place.id }) { files[place.id] = found }
        }
        readAt = Date()
        isReading = false
    }

    /// `known`: the files the library already has, by name and size.
    func hits(for text: String, without known: Set<String>) -> [Hit] {
        let wanted = FilenameParser.normalized(text).split(separator: " ")
        guard !wanted.isEmpty else { return [] }
        var seen = known
        return places.flatMap { files[$0.id] ?? [] }
            .filter { hit in wanted.allSatisfy { hit.words.contains($0) } && seen.insert(Self.mark(hit.name, hit.size)).inserted }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    nonisolated static func mark(_ name: String, _ size: Int64) -> String { "\(size) \(name)" }

    /// Keeps the folder open until the file has been handed to the library.
    func open(_ hit: Hit) async -> FileLease? {
        guard let place = places.first(where: { $0.id == hit.place }) else { return nil }
        return try? await FileLocator.openFolder(place.bookmark)
    }

    @concurrent
    private nonisolated static func list(_ place: Place) async -> [Hit]? {
        guard let lease = try? await FileLocator.openFolder(place.bookmark) else { return nil }
        let keys: [URLResourceKey] = [.isRegularFileKey, .fileSizeKey]
        guard let all = FileManager.default.enumerator(at: lease.url, includingPropertiesForKeys: keys, options: [.skipsHiddenFiles, .skipsPackageDescendants]) else { return nil }
        let depth = lease.url.pathComponents.count
        var found: [Hit] = []
        while let url = all.nextObject() as? URL {
            guard MediaExtensions.isMedia(url), let values = try? url.resourceValues(forKeys: Set(keys)), values.isRegularFile == true else { continue }
            let inside = url.deletingLastPathComponent().pathComponents.dropFirst(depth)
            found.append(Hit(url: url, place: place.id, folder: ([place.name] + inside).joined(separator: " › "), size: Int64(values.fileSize ?? 0),
                             words: FilenameParser.normalized(url.lastPathComponent)))
        }
        return found
    }
}
