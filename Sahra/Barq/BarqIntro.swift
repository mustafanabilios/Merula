import BarqKit
import SwiftUI

/// The first time somebody opens Barq in Merula: what it does, shown rather than told, and what to know before the first film goes.
struct BarqIntro: View {
    let onStart: () -> Void
    /// Only the first time. Later the page is read again from inside Barq.
    var onLater: (() -> Void)?

    @Environment(\.horizontalSizeClass) private var widthClass
    @Environment(\.verticalSizeClass) private var heightClass
    private var isRoomy: Bool { widthClass == .regular && heightClass == .regular }
    @State private var wordsHeight = 0.0
    private static let still = UIImage(named: "WelcomeHarbour") ?? UIImage()

    var body: some View {
        GeometryReader { proxy in
            let isWide = proxy.size.width > proxy.size.height
            if isWide {
                HStack(spacing: 0) {
                    trip.frame(maxWidth: .infinity, maxHeight: .infinity)
                    CenteredScroll { VStack(spacing: Theme.Spacing.xl) { words; buttons }.padding(.horizontal, Theme.Spacing.xl) }.frame(maxWidth: .infinity)
                }
            } else {
                VStack(spacing: Theme.Spacing.m) {
                    GeometryReader { space in
                        // The picture takes what the words leave. Where they need nearly everything, the page scrolls.
                        ScrollView {
                            VStack(spacing: Theme.Spacing.m) {
                                trip.frame(height: max(190, space.size.height - wordsHeight - Theme.Spacing.m))
                                words.onGeometryChange(for: Double.self) { $0.size.height } action: { wordsHeight = $0 }
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .scrollBounceBehavior(.basedOnSize)
                        .scrollIndicators(.hidden)
                    }
                    buttons
                }
                .padding(.horizontal, Theme.Spacing.l)
                .padding(.bottom, Theme.Spacing.s)
                .frame(maxWidth: isRoomy ? 640 : .infinity)
                .frame(maxWidth: .infinity)
            }
        }
        .background(Theme.Colors.background.ignoresSafeArea())
    }

    private var trip: some View { BarqTrip(picture: Self.still) }

    private var words: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.l) {
            Text("Films that travel like lightning")
                .font(isRoomy ? .system(.largeTitle, weight: .bold) : .title.weight(.bold)).foregroundStyle(Theme.Colors.primaryText)
                .accessibilityAddTraits(.isHeader)
            point("bolt.fill", "Straight across", "iPhone, iPad, Android, or a computer’s browser. No internet, no cable, no account.")
            point("captions.bubble.fill", "With their subtitles", "Touch and hold a film in your library, then choose Send with Barq.")
            point("rectangle.stack.fill", "Ready to watch", "Whatever you receive is waiting in your library.")
            Text("The other phone opens Merula or Barq, which is free.").font(.footnote).foregroundStyle(Theme.Colors.secondaryText)
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: 520, alignment: .leading)
    }

    private func point(_ symbol: String, _ title: LocalizedStringKey, _ text: LocalizedStringKey) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: symbol).font(.title3).foregroundStyle(Theme.Colors.accent).frame(width: 30).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline).foregroundStyle(Theme.Colors.primaryText)
                Text(text).font(.subheadline).foregroundStyle(Theme.Colors.secondaryText)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var buttons: some View {
        VStack(spacing: Theme.Spacing.xs) {
            Button(action: onStart) { Text(onLater == nil ? "Done" : "Get Started").frame(maxWidth: .infinity) }
                .buttonStyle(PrimaryButtonStyle())
                .accessibilityIdentifier("barq.start")
            if let onLater {
                Button("Not Now", action: onLater)
                    .font(.body.weight(.medium)).foregroundStyle(Theme.Colors.secondaryText)
                    .frame(minHeight: 44).contentShape(Rectangle())
                    .accessibilityIdentifier("barq.later")
            }
        }
        .frame(maxWidth: 420)
    }
}

/// The way in, at the top of Settings: a small dark room with a bolt in it.
struct BarqCard: View {
    let action: () -> Void
    @State private var strikes = 0

    var body: some View {
        Button(action: action) {
            HStack(spacing: Theme.Spacing.m) {
                Image(systemName: "bolt.fill")
                    .font(.system(size: 24, weight: .black)).foregroundStyle(Theme.Colors.onAccent)
                    .symbolEffect(.bounce, value: strikes)
                    .frame(width: 52, height: 52)
                    .background(Theme.Colors.beak, in: Circle())
                VStack(alignment: .leading, spacing: 3) {
                    Text("Barq").font(.title3.weight(.bold)).foregroundStyle(Self.ivory)
                    Text("Send and receive films, phone to phone, without internet").font(.subheadline).foregroundStyle(Self.ivory.opacity(0.72))
                        .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.forward").font(.footnote.weight(.semibold)).foregroundStyle(Self.ivory.opacity(0.5))
            }
            .padding(Theme.Spacing.l)
            .frame(maxWidth: .infinity)
            .background { room }
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle(scale: 0.985))
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("settings.barq")
        .task {
            try? await Task.sleep(for: .milliseconds(450))
            strikes += 1
        }
    }

    private static let ivory = Color(hex: 0xF7F1E5)

    /// Dark in both appearances, like a cinema: the light comes from the bolt.
    private var room: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: 0x22242D), Color(hex: 0x0B0C10)], startPoint: .topLeading, endPoint: .bottomTrailing)
            GeometryReader { space in
                BarqBolt().fill(Theme.Colors.beak.opacity(0.13))
                    .frame(width: space.size.height * 1.9, height: space.size.height * 1.9)
                    .position(x: space.size.width * 0.84, y: space.size.height * 0.5)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous).strokeBorder(.white.opacity(0.08), lineWidth: 1) }
        // The bolt stands the same way round in every language.
        .environment(\.layoutDirection, .leftToRight)
    }
}
