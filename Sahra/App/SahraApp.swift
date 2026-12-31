import BarqKit
import SahraCore
import SwiftData
import SwiftUI

@main
struct SahraApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @State private var model = AppModel()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            if LaunchOptions.hostsTests { Color.black } else {
                RootView()
                    .environment(model)
                    .environment(model.preferences)
                    .environment(model.library)
                    .environment(model.player)
                    .modelContainer(model.container)
                    .tint(Theme.Colors.accent)
                    .preferredColorScheme(model.preferences.appearance.colorScheme)
                    .onOpenURL { url in Task { await model.open(url) } }
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { model.library.refresh() }
            if phase == .background { model.player.savePosition() }
        }
        .commands { PlaybackCommands(player: model.player) }
    }
}

/// Builds the app's parts once and connects them.
@Observable
final class AppModel {
    @ObservationIgnored let container: ModelContainer
    @ObservationIgnored let preferences: Preferences
    @ObservationIgnored let library: LibraryStore
    @ObservationIgnored let subtitleService: SubtitleService
    @ObservationIgnored let files: FileSearch
    @ObservationIgnored let player: PlaybackCenter
    /// Screens over the app that have to make room when a film starts.
    var sheet: AppSheet?
    /// The opening scene covers the app until it has played.
    var showsSplash = !LaunchOptions.skipsIntroduction
    /// Where in the library to go next. The tabs take it from here.
    var destination: LibrarySection?
    /// Films on their way from Barq into the library.
    @ObservationIgnored private var arrivals: [URL: Task<UUID?, Never>] = [:]
    var showsWelcome: Bool { !LaunchOptions.skipsIntroduction && preferences.welcomeVersion < WelcomeScreen.version }

    init(inMemory: Bool = LaunchOptions.usesTemporaryLibrary, subtitleService: SubtitleService = SubtitleService()) {
        let schema = Schema([MediaItem.self, LinkedFolder.self])
        do {
            container = try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema, isStoredInMemoryOnly: inMemory)])
        } catch {
            // A damaged store must not lock people out of their films. The files themselves are untouched.
            Log.app.fault("The library store could not be opened: \(error.localizedDescription, privacy: .public)")
            Self.setAside(ModelConfiguration(schema: schema).url)
            do { container = try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema)]) } catch {
                fatalError("No library store can be created: \(error)")
            }
        }
        preferences = inMemory ? Preferences(store: LaunchOptions.temporaryDefaults) : Preferences()
        if let appearance = LaunchOptions.appearance { preferences.appearance = appearance }
        let finder = ArtworkFinder(key: { ServiceKey.tmdb.value })
        library = LibraryStore(context: container.mainContext, preferences: preferences, artworkFinder: finder)
        self.subtitleService = subtitleService
        files = inMemory ? FileSearch(store: LaunchOptions.temporaryDefaults) : FileSearch()
        player = PlaybackCenter(library: library, preferences: preferences,
                                subtitles: SubtitleController(library: library, service: subtitleService, preferences: preferences))
        if !LaunchOptions.hostsTests { BarqDoor.connect(to: self) }
    }

    /// Barq has put a film into Merula's folder.
    func arrive(_ url: URL) { arrivals[url] = Task { await library.adopt(url)?.id } }

    /// Straight to what has just arrived: one film starts, several wait side by side.
    func watch(_ urls: [URL]) async {
        sheet = nil
        var items: [MediaItem] = []
        for url in urls { if let id = await arrivals[url]?.value, let item = library.item(id) { items.append(item) } }
        arrivals = [:]
        if items.count == 1 { player.play(items[0]) } else if !items.isEmpty { destination = .recent }
    }

    /// A file or link from another app: into the library and straight onto the screen.
    func open(_ url: URL) async {
        // Films that are moving between two phones go first. The new one waits in the library.
        guard BarqHost.shared.makeRoom() else {
            if url.isFileURL { _ = await library.receive(url) } else { _ = try? library.addLink(url.absoluteString) }
            return
        }
        sheet = nil
        if url.isFileURL {
            if MediaExtensions.subtitle.contains(url.pathExtension.lowercased()) {
                if player.item != nil { player.subtitles.add(url) } else { await library.add([url]) }
                return
            }
            if let item = await library.receive(url) { player.play(item) }
        } else if let item = try? library.addLink(url.absoluteString) {
            player.play(item)
        }
    }

    /// The short film that comes with the app: something to try the player on before the first own video.
    /// It goes into Merula's folder like any other file, and can be removed like any other.
    func playSample() async {
        guard let source = Bundle.main.url(forResource: "First Song", withExtension: "mp4") else { return }
        let target = AppFolders.own.appending(path: String(localized: "First Song") + ".mp4")
        if !FileManager.default.fileExists(atPath: target.path) { try? FileManager.default.copyItem(at: source, to: target) }
        if let item = await library.add([target]).first { player.play(item) }
    }

    private static func setAside(_ store: URL) {
        let stamp = Int(Date().timeIntervalSince1970)
        for suffix in ["", "-wal", "-shm"] {
            let file = URL(filePath: store.path + suffix)
            try? FileManager.default.moveItem(at: file, to: URL(filePath: store.path + ".damaged-\(stamp)" + suffix))
        }
    }
}

enum AppSheet: Identifiable, Hashable {
    case settings, addLink, news
    case details(UUID)
    var id: Self { self }
}

/// Switches for automated tests. The App Store build ignores all of them.
nonisolated enum LaunchOptions {
    #if DEBUG
    static var arguments: [String] { ProcessInfo.processInfo.arguments }
    /// The unit tests run inside the app. Its own screens would only take time away from them.
    static let hostsTests = ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
    #else
    static var arguments: [String] { [] }
    static let hostsTests = false
    #endif
    /// Tests start in the library, unless they came for the opening scene.
    static var skipsIntroduction: Bool { usesTemporaryLibrary && !arguments.contains("-SahraIntroduction") }
    /// Pretends that the screen is folded, on Simulators that cannot fold: "table" or "book".
    static func fold(in size: CGSize) -> Fold? {
        switch value("-SahraFold") {
        case "table": Fold(frame: CGRect(x: 0, y: size.height / 2 - 20, width: size.width, height: 40), isHorizontal: true)
        case "book": Fold(frame: CGRect(x: size.width / 2 - 20, y: 0, width: 40, height: size.height), isHorizontal: false)
        default: nil
        }
    }
    static var usesTemporaryLibrary: Bool { arguments.contains("-SahraTemporaryLibrary") }
    /// Folder with sample media, readable in the Simulator only.
    static var sampleFolder: String? { value("-SahraSamples") }
    /// "light" or "dark", for screenshots.
    static var appearance: AppAppearance? { value("-SahraAppearance").flatMap(AppAppearance.init) }
    /// A film or song that opens by itself, by the start of its file name, and the library instead of Home.
    static var opens: String? { value("-SahraOpen") }
    static var startsInLibrary: Bool { value("-SahraPlace") == "library" }
    /// A folder that search may look into, as if somebody had just chosen it.
    static var searchFolder: String? { value("-SahraSearchFolder") }
    static var showsNews: Bool { arguments.contains("-SahraNews") }
    /// What the workflow "Barq in Merula" wants to see: "send", "android" or "web".
    static var barqProbe: String? { value("-SahraBarqProbe") }
    static var isForStore: Bool { arguments.contains("-SahraStore") }
    /// Slow test machines need more than a few seconds to find a button.
    static var keepsControls: Bool { arguments.contains("-SahraKeepsControls") }
    static var temporaryDefaults: UserDefaults {
        let name = "sahra.temporary"
        UserDefaults().removePersistentDomain(forName: name)
        return UserDefaults(suiteName: name) ?? .standard
    }

    private static func value(_ name: String) -> String? {
        guard let index = arguments.firstIndex(of: name), index + 1 < arguments.count else { return nil }
        return arguments[index + 1]
    }
}

final class AppDelegate: NSObject, UIApplicationDelegate {
    /// The rotate button holds the player in landscape until it closes.
    static var orientations: UIInterfaceOrientationMask = .allButUpsideDown

    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        BarqHost.appWillFinishLaunching()
        return true
    }

    func application(_ application: UIApplication, supportedInterfaceOrientationsFor window: UIWindow?) -> UIInterfaceOrientationMask {
        UIDevice.current.userInterfaceIdiom == .pad ? .all : Self.orientations
    }

    static func hold(_ mask: UIInterfaceOrientationMask, in scene: UIWindowScene?) {
        guard orientations != mask else { return }
        orientations = mask
        guard let scene else { return }
        scene.keyWindow?.rootViewController?.setNeedsUpdateOfSupportedInterfaceOrientations()
        scene.requestGeometryUpdate(.iOS(interfaceOrientations: mask))
    }
}

/// Keyboard shortcuts, also listed when ⌘ is held on iPad.
struct PlaybackCommands: Commands {
    let player: PlaybackCenter

    var body: some Commands {
        CommandMenu("Playback") {
            Button("Play or Pause") { player.togglePlayPause() }.keyboardShortcut(.space, modifiers: []).disabled(!player.isPlayerPresented)
            Button("Back") { player.skip(-player.skipSeconds) }.keyboardShortcut(.leftArrow, modifiers: []).disabled(!player.isPlayerPresented)
            Button("Forward") { player.skip(player.skipSeconds) }.keyboardShortcut(.rightArrow, modifiers: []).disabled(!player.isPlayerPresented)
            Divider()
            Button("Next") { player.next() }.keyboardShortcut(.rightArrow, modifiers: .command).disabled(!player.hasNext)
            Button("Previous") { player.previous() }.keyboardShortcut(.leftArrow, modifiers: .command).disabled(!player.hasPrevious)
            Button("Change Picture Size") { player.setFit(player.fit.next) }.keyboardShortcut("f", modifiers: []).disabled(!player.isPlayerPresented)
        }
    }
}
