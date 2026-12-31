import Foundation
import SwiftUI

/// User preferences. Views observe the shared instance; background code reads the static accessors.
final class AppSettings: ObservableObject {
    static let shared = AppSettings()

    private enum Key {
        static let deviceName = "barq.deviceName"
        static let deviceID = "barq.deviceID"
        static let saveMedia = "barq.saveMediaToPhotos"
        static let onboarded = "barq.onboarded"
        static let sawIntro = "barq.sawIntro"
        static let seenVersion = "barq.seenVersion"
    }

    private let defaults = UserDefaults.standard

    @Published var deviceName: String {
        didSet { defaults.set(deviceName, forKey: Key.deviceName) }
    }

    @Published var saveMediaToPhotos: Bool {
        didSet { defaults.set(saveMediaToPhotos, forKey: Key.saveMedia) }
    }

    @Published var onboarded: Bool {
        didSet { defaults.set(onboarded, forKey: Key.onboarded) }
    }

    /// The pages that explain Barq the first time.
    @Published var sawIntro: Bool {
        didSet { defaults.set(sawIntro, forKey: Key.sawIntro) }
    }

    /// The version whose news this person has seen.
    var seenVersion: String? {
        get { defaults.string(forKey: Key.seenVersion) }
        set { defaults.set(newValue, forKey: Key.seenVersion) }
    }

    let deviceID: String

    private init() {
        let defaults = UserDefaults.standard
        defaults.register(defaults: [Key.saveMedia: true])
        deviceName = defaults.string(forKey: Key.deviceName) ?? ""
        saveMediaToPhotos = defaults.bool(forKey: Key.saveMedia)
        onboarded = defaults.bool(forKey: Key.onboarded)
        sawIntro = true // Merula's own page comes first
        if let id = defaults.string(forKey: Key.deviceID) {
            deviceID = id
        } else {
            let id = UUID().uuidString
            defaults.set(id, forKey: Key.deviceID)
            deviceID = id
        }
    }

    /// The name other devices see.
    var displayName: String {
        let trimmed = deviceName.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? String(localized: "iPhone") : trimmed
    }

    // Thread-safe reads for non-UI code.
    static var saveMediaToPhotos: Bool { UserDefaults.standard.bool(forKey: Key.saveMedia) }
}
