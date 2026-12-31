import SwiftUI

/// Barq's screens, once it is open.
public struct BarqStage: View {
    private let host = BarqHost.shared

    public init() {}

    public var body: some View {
        if let flow = host.flow { Screens(flow: flow) }
    }

    /// They are made for an upright phone. Where there is more room, the two big buttons use all of it, and every other screen stands
    /// in the middle, as wide as a phone lying down.
    private struct Screens: View {
        @ObservedObject var flow: Flow
        @ObservedObject private var center = TransferCenter.shared
        @ObservedObject private var settings = AppSettings.shared
        @Environment(\.horizontalSizeClass) private var width
        @Environment(\.verticalSizeClass) private var height

        var body: some View {
            let isRoomy = width == .regular && height == .regular
            let isHome = flow.screen == .home && center.active == nil && settings.onboarded
            RootView(flow: flow)
                .frame(maxWidth: isRoomy && !isHome ? 620 : .infinity)
                .padding(.vertical, isRoomy ? 12 : 0)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Theme.page.ignoresSafeArea())
                .tint(Theme.ink)
                .overlay(alignment: .topLeading) {
                    // Barq's first question has no way back of its own.
                    if !settings.onboarded { RoundButton(symbol: "xmark", label: "Close") { BarqHost.shared.close() }.padding(20) }
                }
        }
    }
}

/// Send and Receive: one above the other on a phone, side by side when there is more width than height.
struct BarqTiles<Tiles: View>: View {
    @ViewBuilder let tiles: Tiles

    var body: some View {
        GeometryReader { space in
            let layout = space.size.width > space.size.height ? AnyLayout(HStackLayout(spacing: 16)) : AnyLayout(VStackLayout(spacing: 16))
            layout { tiles }.frame(width: space.size.width, height: space.size.height)
        }
    }
}

/// On the screen that says "It's here!".
struct ArrivedButton: View {
    private let host = BarqHost.shared

    var body: some View {
        switch host.films.count {
        case 0: BigButton(title: "See the files", symbol: "folder", filled: false) { openReceivedFolder() }
        case 1: BigButton(title: "Watch Now", symbol: "play.fill") { host.watch() }
        default: BigButton(title: "Open Library", symbol: "rectangle.stack") { host.watch() }
        }
    }
}

/// A film falls apart into dots, leaves as lightning, and comes back whole: the same drawing as in a real transfer.
public struct BarqTrip: View {
    private let picture: Poster
    @State private var round = 0
    @State private var isReady = DotPipeline.shared != nil
    @Environment(\.accessibilityReduceMotion) private var calm

    public init(picture: UIImage) { self.picture = Self.poster(picture) }

    public var body: some View {
        GeometryReader { space in
            if isReady, !calm {
                OneWay(picture: picture, isLeaving: round % 2 == 0, size: space.size) { round += 1 }.id(round)
            } else {
                Image(uiImage: picture.image).resizable().aspectRatio(Poster.aspect, contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        // Lightning looks the same in every language.
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityHidden(true)
        .task {
            while !isReady, !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 100_000_000)
                isReady = DotPipeline.shared != nil
            }
        }
    }

    @MainActor private static var made: (from: UIImage, poster: Poster)?

    /// Sorting the dots takes a moment, and this view is made again and again.
    @MainActor private static func poster(_ image: UIImage) -> Poster {
        if let made, made.from === image { return made.poster }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let scale = max(Poster.size.width / image.size.width, Poster.size.height / image.size.height)
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let poster = Poster(image: UIGraphicsImageRenderer(size: Poster.size, format: format).image { _ in
            image.draw(in: CGRect(x: (Poster.size.width - size.width) / 2, y: (Poster.size.height - size.height) / 2, width: size.width, height: size.height))
        })
        made = (image, poster)
        return poster
    }

    private struct OneWay: View {
        let picture: Poster
        let isLeaving: Bool
        let size: CGSize
        let done: () -> Void

        @StateObject private var stage = StageModel()
        @Environment(\.colorScheme) private var scheme
        @State private var spot = PictureSpot()
        @State private var began: Date?
        @State private var struckAt: Date?

        private static let seconds = 1.9

        var body: some View {
            let gap = size.height * 0.24
            let height = max(1, min(size.height - gap - 8, (size.width - 24) / Poster.aspect))
            let place = CGRect(x: (size.width - height * Poster.aspect) / 2, y: gap, width: height * Poster.aspect, height: height)
            ZStack(alignment: .top) {
                DotStage(scene: scene, spot: placed(place), model: stage) { began.map { Date().timeIntervalSince($0) / Self.seconds } ?? 0 }
                Strike(sending: isLeaving, start: struckAt).frame(height: gap)
                if !isLeaving {
                    Image(uiImage: picture.image).resizable()
                        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                        .frame(width: place.width, height: place.height)
                        .offset(y: gap)
                        .opacity(stage.revealed ? 1 : 0)
                        .animation(.easeInOut(duration: 0.5).delay(0.5), value: stage.revealed)
                }
            }
            .frame(width: size.width, height: size.height, alignment: .top)
            .task {
                try? await Task.sleep(nanoseconds: isLeaving ? 900_000_000 : 50_000_000)
                guard !Task.isCancelled else { return }
                struckAt = Date()
                began = Date().addingTimeInterval(0.3)
                try? await Task.sleep(nanoseconds: 3_000_000_000)
                struckAt = nil
                if !isLeaving { try? await Task.sleep(nanoseconds: 2_600_000_000) }
                if !Task.isCancelled { done() }
            }
        }

        private var scene: DotStage.Scene {
            DotStage.Scene(poster: picture, top: 0, dark: scheme == .dark, sending: isLeaving, running: began != nil, late: false, done: began != nil, held: false, calm: false)
        }

        private func placed(_ rect: CGRect) -> PictureSpot {
            spot.rect = rect
            return spot
        }
    }
}

/// Barq's bolt, for Merula's own screens.
public struct BarqBolt: Shape {
    public init() {}
    public func path(in rect: CGRect) -> Path { BoltShape.path(in: rect) }
}
