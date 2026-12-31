import BarqKit
import SahraCore
import SwiftUI

/// Merula's side of Barq: what it looks like here, what may travel, and what happens to a film that comes.
enum BarqDoor {
    static func connect(to model: AppModel) {
        BarqLook.current = BarqLook(page: Theme.Colors.background, card: Theme.Colors.secondaryBackground, line: Theme.Colors.hairline,
                                    ink: Theme.Colors.primaryText, muted: Theme.Colors.secondaryText,
                                    night: Color(hex: 0x0B0C10), spark: Theme.Colors.beak, onSpark: Theme.Colors.onAccent)
        let host = BarqHost.shared
        host.plays = { MediaExtensions.isMedia(URL(filePath: "/" + $0)) }
        host.onArrival = { [weak model] url in model?.arrive(url) }
        host.onWatch = { [weak model] urls in Task { await model?.watch(urls) } }
    }

    /// Opens Barq with these titles ready to go. A film takes its subtitles along.
    static func send(_ items: [MediaItem], from library: LibraryStore) async {
        let parcels = await pack(items, from: library)
        if !parcels.isEmpty { BarqHost.shared.open(from: .library, sending: parcels) }
    }

    /// All or nothing: nobody should think that a film went along when it did not.
    static func pack(_ items: [MediaItem], from library: LibraryStore) async -> [BarqParcel] {
        var parcels: [BarqParcel] = []
        for item in items where !item.isRemote {
            guard let lease = try? await library.open(item) else {
                library.problem = .unreadable(item.fileName)
                return []
            }
            let picture = await ArtworkStore.shared.image(for: item.id, pixels: 720)?.cgImage
            parcels.append(BarqParcel(url: lease.url, name: lease.url.lastPathComponent, picture: picture, lease: lease))
            for (name, file) in await subtitles(of: item, at: lease.url) { parcels.append(BarqParcel(url: file, name: name)) }
        }
        return parcels
    }

    /// One subtitle for each language, named after the film, so that any player on the other phone finds it.
    static func subtitles(of item: MediaItem, at film: URL) async -> [(name: String, file: URL)] {
        let base = film.deletingPathExtension().lastPathComponent
        // The one this person reads comes first, then the newest.
        let chosen = item.subtitleFiles.filter { item.subtitleChoice == .file($0.id) }
        var files = (chosen + item.subtitleFiles.reversed()).map { (language: $0.language, file: AppFolders.subtitles.appending(path: $0.fileName)) }
        let known = Set(item.subtitleFiles.compactMap(\.reference))
        files += await SubtitleController.sidecars(of: film).filter { !known.contains($0.url.lastPathComponent) }.map { (language: $0.language, file: $0.url) }
        var languages: Set<String> = []
        return files.compactMap { language, file in
            guard languages.insert(language ?? "").inserted, FileManager.default.fileExists(atPath: file.path) else { return nil }
            return ([base, language, file.pathExtension].compactMap { $0 }.joined(separator: "."), file)
        }
    }
}

extension MediaItem {
    /// A link has no file to send.
    var canTravel: Bool { !isRemote && !isMissing }
}

extension View {
    /// Shows Barq over this screen when it was opened from here.
    func barqCover(_ door: BarqHost.Door) -> some View { modifier(BarqCover(door: door)) }
}

private struct BarqCover: ViewModifier {
    let door: BarqHost.Door
    @Environment(Preferences.self) private var preferences
    private let host = BarqHost.shared

    func body(content: Content) -> some View {
        content.fullScreenCover(isPresented: Binding(get: { host.door == door }, set: { if !$0 { host.close() } }), onDismiss: { host.closed() }) {
            BarqRoom().preferredColorScheme(preferences.appearance.colorScheme)
        }
    }
}

private struct BarqRoom: View {
    @Bindable private var host = BarqHost.shared
    @Environment(\.horizontalSizeClass) private var width
    @Environment(\.verticalSizeClass) private var height

    private var scene: UIWindowScene? { UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first }

    var body: some View {
        ZStack {
            if host.needsIntro {
                BarqIntro(onStart: { host.introDone() }, onLater: { host.close() }).transition(.opacity)
            } else {
                BarqStage().transition(.opacity)
            }
        }
        .animation(Motion.scene, value: host.needsIntro)
        .sheet(isPresented: $host.showsIntroAgain) { BarqIntro(onStart: { host.showsIntroAgain = false }) }
        .sheet(isPresented: $host.isPickingFilms, onDismiss: { host.pickerClosed() }) { FilmPicker() }
        // Barq's screens are made for an upright phone. iPad and the open iPhone Duo have room for them either way.
        .onChange(of: width == .regular && height == .regular, initial: true) { _, isRoomy in
            AppDelegate.hold(isRoomy ? .allButUpsideDown : .portrait, in: scene)
        }
        .onDisappear { AppDelegate.hold(.allButUpsideDown, in: scene) }
    }
}
