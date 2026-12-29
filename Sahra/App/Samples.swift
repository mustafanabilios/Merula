import Foundation
import SahraCore

/// Fills a temporary library from a folder, for screenshots and interface tests. Runs only with a launch argument.
enum Samples {
    static func load(from path: String, into library: LibraryStore) async {
        let folder = URL(filePath: path)
        let files = ((try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? [])
            .filter { MediaExtensions.isMedia($0) }.sorted { $0.lastPathComponent < $1.lastPathComponent }
        let items = await library.add(files)
        await library.waitForInspection()
        for (index, item) in items.enumerated() {
            guard let pose = poses[index % poses.count], item.duration > 0 else { continue }
            item.position = item.duration * pose
            item.lastPlayedAt = Date().addingTimeInterval(Double(-index) * 5000)
        }
        for item in items.prefix(3) { item.isFavorite = true }
        library.save()
    }

    private static let poses: [Double?] = [0.42, 0.71, nil, 0.18, nil, nil]
}
