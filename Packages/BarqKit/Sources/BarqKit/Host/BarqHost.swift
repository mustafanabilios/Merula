import AVFoundation
import PhotosUI
import SwiftUI

/// Something from Merula's library that is about to travel.
public struct BarqParcel {
    let url: URL
    let name: String
    let picture: CGImage?
    let lease: AnyObject?

    /// - Parameters:
    ///   - picture: what the other phone sees flying in. Without one Barq makes its own from the file.
    ///   - lease: kept until Barq closes, for files that are only readable while somebody holds on to them.
    public init(url: URL, name: String, picture: CGImage? = nil, lease: AnyObject? = nil) {
        (self.url, self.name, self.picture, self.lease) = (url, name, picture, lease)
    }
}

/// The bridge between Merula and Barq. Every way into Barq goes through `open`, and closing it stops everything Barq was doing.
///
/// Barq's own code is in `Vendor` and is replaced by `scripts/sync_barq.sh`; a sync never touches this folder.
@MainActor
@Observable
public final class BarqHost {
    public static let shared = BarqHost()

    /// The screen Barq was opened from. Barq covers it, and closing Barq leads back there.
    public enum Door: Sendable { case settings, library }

    /// Nil while Barq is closed.
    public private(set) var door: Door?
    /// The first time, Merula explains what this is.
    public private(set) var needsIntro: Bool
    /// Somebody wants to read that page again.
    public var showsIntroAgain = false
    private(set) var flow: Flow?

    /// Barq's lightning: the first time Barq is opened after Merula starts, as in Barq itself. Never on the way to sending a film.
    private(set) var playsSplash = false

    // MARK: What Merula tells Barq

    /// Whether Merula can play a file of this name.
    @ObservationIgnored public var plays: (String) -> Bool = { _ in false }
    /// A file that Merula can play has arrived, and lies in Merula's own folder.
    @ObservationIgnored public var onArrival: (URL) -> Void = { _ in }
    /// Barq has closed because somebody wants to see what came.
    @ObservationIgnored public var onWatch: ([URL]) -> Void = { _ in }

    @ObservationIgnored private var splashPlayed = false
    @ObservationIgnored private var leases: [AnyObject] = []
    @ObservationIgnored private var toWatch: [URL] = []
    /// The cover is still sliding away. A tap in that moment waits for it.
    @ObservationIgnored private var closingSince: Date?
    @ObservationIgnored private var tapWhileClosing: (door: Door, parcels: [BarqParcel], at: Date)?
    private var arrivals: [(url: URL, at: Date)] = []

    private static let introKey = "barq.introduced"

    private init() { needsIntro = !UserDefaults.standard.bool(forKey: Self.introKey) }

    /// Has to run before the app has finished launching. Starts nothing.
    public nonisolated static func appWillFinishLaunching() { BarqLaunch.run() }

    // MARK: Opening

    /// Opens Barq, with films ready to send if any are given.
    public func open(from door: Door, sending parcels: [BarqParcel] = []) {
        guard self.door == nil else { return }
        if let closingSince, Date().timeIntervalSince(closingSince) < 3 {
            tapWhileClosing = (door, parcels, Date())
            return
        }
        closingSince = nil
        start(with: parcels)
        self.door = door
    }

    public func introDone() {
        UserDefaults.standard.set(true, forKey: Self.introKey)
        needsIntro = false
    }

    private func start(with parcels: [BarqParcel]) {
        FileStore.cleanCaches()
        AndroidLink.forgetOldNetworks()
        if DotPipeline.shared == nil { DotPipeline.prepare() } // the travelling picture; nothing waits for it
        WiFiMonitor.shared.start()
        playsSplash = !splashPlayed && parcels.isEmpty && !needsIntro && AppSettings.shared.onboarded
        splashPlayed = true
        let flow = Flow()
        self.flow = flow
        let files = pack(parcels)
        guard !files.isEmpty else { return }
        flow.selection.restore(files)
        flow.go(.sendWho)
    }

    // MARK: Picking from the library

    /// Merula shows its library to choose from.
    public var isPickingFilms = false
    @ObservationIgnored private var onPicked: (([OutgoingFile]) -> Void)?
    @ObservationIgnored private var picked: [BarqParcel] = []

    func pickFilms(_ done: @escaping ([OutgoingFile]) -> Void) {
        onPicked = done
        picked = []
        isPickingFilms = true
    }

    /// The choice is made. It counts once the library has slid away, because a new screen in the middle of that can get lost.
    public func choose(_ parcels: [BarqParcel]) {
        picked = parcels
        isPickingFilms = false
    }

    public func pickerClosed() {
        let files = pack(picked)
        if !files.isEmpty, door != nil { onPicked?(files) }
        (onPicked, picked) = (nil, [])
    }

    /// Nothing is copied, however big a film is: Barq gets links to the files. It throws the links away when it is done, never the films.
    private func pack(_ parcels: [BarqParcel]) -> [OutgoingFile] {
        guard !parcels.isEmpty else { return [] }
        let folder = FileStore.newFolder(in: FileStore.outgoingRoot)
        return parcels.compactMap { parcel in
            let link = FileStore.uniqueURL(in: folder, name: parcel.name)
            guard FileManager.default.fileExists(atPath: parcel.url.path),
                  (try? FileManager.default.createSymbolicLink(atPath: link.path, withDestinationPath: parcel.url.path)) != nil else { return nil }
            if let picture = parcel.picture { Self.pictures.withLock { $0[link.path] = picture } }
            if let lease = parcel.lease { leases.append(lease) }
            return OutgoingFile(url: link, name: link.lastPathComponent)
        }
    }

    // MARK: Closing

    /// Barq's close button. Not reachable while a transfer is running: its screen covers it.
    public func close() {
        guard door != nil else { return }
        shutDown()
        showsIntroAgain = false
        isPickingFilms = false
        closingSince = Date()
        door = nil
    }

    /// A film opened from another app wants the screen. A running transfer goes first.
    /// - Returns: whether the screen is free now.
    @discardableResult
    public func makeRoom() -> Bool {
        guard door != nil else { return true }
        guard !TransferCenter.shared.isBusy else { return false }
        close()
        return true
    }

    /// After the cover has gone.
    public func closed() {
        shutDown()
        flow = nil
        leases = []
        arrivals = []
        Self.pictures.withLock { $0 = [:] }
        closingSince = nil
        if !toWatch.isEmpty {
            onWatch(toWatch)
            toWatch = []
            tapWhileClosing = nil
        } else if let tap = tapWhileClosing {
            tapWhileClosing = nil
            if Date().timeIntervalSince(tap.at) < 5 { open(from: tap.door, sending: tap.parcels) }
        }
    }

    /// Nothing of Barq keeps listening, looking around or running once it is closed.
    private func shutDown() {
        guard let flow else { return }
        let center = TransferCenter.shared
        if center.incoming != nil { center.answer(accept: false) }
        if center.active?.isFinal == true { center.dismissActive() } else if center.active != nil { center.cancelActive() }
        flow.goHome()   // stops the Android link and the browser page, and drops the picked files
        PeerService.shared.set(.off)
        WiFiMonitor.shared.stop()
        UIApplication.shared.isIdleTimerDisabled = false
    }

    // MARK: Receiving

    /// Pictures go to Photos. A film stays in Merula, unless it is part of a photo library that moves as a whole.
    nonisolated static func belongsInPhotos(_ group: [Arrived]) -> Bool {
        let kinds = group.map { FileKind.of(name: $0.name) }
        return !kinds.isEmpty && kinds.allSatisfy(\.isMedia) && (kinds.contains(.image) || group.contains { $0.info != nil })
    }

    /// Called for every file that has found its place in Merula's folder.
    nonisolated static func arrived(_ url: URL) {
        guard FileManager.default.fileExists(atPath: url.path) else { return }
        DispatchQueue.main.async { MainActor.assumeIsolated { shared.note(url) } }
    }

    private func note(_ url: URL) {
        arrivals.append((url, Date()))
        if plays(url.lastPathComponent) { onArrival(url) }
    }

    /// What came with the transfer on the screen and can be watched.
    var films: [URL] {
        let since = TransferCenter.shared.active?.startedAt ?? .distantPast
        return arrivals.filter { $0.at >= since && plays($0.url.lastPathComponent) }.map(\.url)
    }

    var hasFilms: Bool { !films.isEmpty }

    func watch() {
        toWatch = films
        close()
    }

    // MARK: Pictures

    private nonisolated static let pictures = Locked<[String: CGImage]>([:])

    /// The poster of a film from the library, for a file that is about to be sent.
    nonisolated static func picture(of url: URL) -> CGImage? { pictures.withLock { $0[url.path] } }

    // MARK: Screens

    /// Apple's photo or file picker is on the screen, or still sliding away.
    static var isPickerOpen: Bool {
        for window in UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).flatMap(\.windows) {
            var top = window.rootViewController
            while let next = top?.presentedViewController {
                if next is PHPickerViewController || next is UIDocumentPickerViewController { return true }
                top = next
            }
        }
        return false
    }

    /// iPad and the open iPhone Duo are held every way round; the camera's picture has to turn with them.
    static func turnCamera(_ view: UIView) {
        guard let link = (view.layer as? AVCaptureVideoPreviewLayer)?.connection, let scene = view.window?.windowScene else { return }
        let angle: CGFloat = switch scene.interfaceOrientation {
        case .landscapeRight: 0
        case .landscapeLeft: 180
        case .portraitUpsideDown: 270
        default: 90
        }
        if link.isVideoRotationAngleSupported(angle) { link.videoRotationAngle = angle }
    }
}

/// A value that several threads share.
final class Locked<Value>: @unchecked Sendable {
    private let lock = NSLock()
    private var value: Value
    init(_ value: Value) { self.value = value }
    func withLock<Result>(_ work: (inout Value) -> Result) -> Result { lock.withLock { work(&value) } }
}
