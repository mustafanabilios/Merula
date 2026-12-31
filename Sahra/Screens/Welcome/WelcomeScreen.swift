import SahraCore
import SwiftUI

/// Four short pages on what makes Merula different, shown once. The one question worth asking, the subtitle language, is answered on the way.
struct WelcomeScreen: View {
    enum Exit { case start, sample }
    /// Raise it when the pages have something new to say.
    static let version = 1

    let onFinished: (Exit) -> Void

    private enum Page: Int, CaseIterable, Identifiable {
        case formats, subtitles, resume, privacy
        var id: Self { self }
        var next: Page? { Page(rawValue: rawValue + 1) }

        var title: LocalizedStringResource {
            switch self {
            case .formats: "Plays what you have"
            case .subtitles: "Subtitles come to you"
            case .resume: "Always where you left off"
            case .privacy: "Just you and your films"
            }
        }

        var text: LocalizedStringResource {
            switch self {
            case .formats: "MKV, MP4, AVI, WebM and many more. Nothing to convert, nothing to wait for."
            case .subtitles: "Open a film and Merula looks for subtitles in your language. Which one do you read?"
            case .resume: "Stop any film, any time. Merula remembers the second. Swipe to jump, hold for double speed."
            case .privacy: "No ads, no account, no tracking. Your videos are never uploaded anywhere."
            }
        }
    }

    @State private var page = Page.formats
    @Environment(Preferences.self) private var preferences
    @Environment(\.horizontalSizeClass) private var widthClass
    @Environment(\.verticalSizeClass) private var heightClass
    @ScaledMetric(relativeTo: .largeTitle) private var bigTitle = 46.0

    /// iPad and the open iPhone Duo: larger words, and a page that does not fall apart into a top and a bottom.
    private var isRoomy: Bool { widthClass == .regular && heightClass == .regular }

    var body: some View {
        GeometryReader { proxy in
            let isWide = proxy.size.width > proxy.size.height
            VStack(spacing: 0) {
                HStack {
                    WordmarkView().frame(height: 34)
                    Spacer()
                    Button("Skip") { onFinished(.start) }
                        .font(.body.weight(.medium)).foregroundStyle(Theme.Colors.secondaryText)
                        .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                        .opacity(page.next == nil ? 0 : 1).disabled(page.next == nil).accessibilityHidden(page.next == nil)
                        .accessibilityIdentifier("welcome.skip")
                }
                .padding(.horizontal, Theme.Spacing.l)
                .padding(.top, Theme.Spacing.s)

                VStack(spacing: 0) {
                    TabView(selection: $page) {
                        ForEach(Page.allCases) { shown in view(of: shown, isWide: isWide).tag(shown) }
                    }
                    .tabViewStyle(.page(indexDisplayMode: .never))
                    footer(isWide: isWide)
                }
                .frame(maxHeight: isRoomy ? 1000 : .infinity)
                .frame(maxHeight: .infinity)
            }
            .frame(maxWidth: .infinity)
        }
        .background(Theme.Colors.background.ignoresSafeArea())
        .sensoryFeedback(.selection, trigger: page)
        .onChange(of: page) { old, _ in
            // That page explained it, and the switch on it was left on or turned off.
            if old == .subtitles { preferences.subtitles.knowsAboutOnline = true }
        }
    }

    @ViewBuilder private func view(of shown: Page, isWide: Bool) -> some View {
        if isWide {
            // Two equal halves: on iPhone Duo the fold runs between them.
            HStack(spacing: 0) {
                art(shown).padding(Theme.Spacing.l).frame(maxWidth: .infinity, maxHeight: .infinity)
                CenteredScroll { words(shown, isCentered: false).padding(.horizontal, Theme.Spacing.xl) }.frame(maxWidth: .infinity)
            }
        } else {
            VStack(spacing: Theme.Spacing.l) {
                art(shown).frame(maxWidth: isRoomy ? 700 : 560, maxHeight: .infinity).padding(.horizontal, Theme.Spacing.l)
                words(shown, isCentered: true).padding(.horizontal, Theme.Spacing.xl).padding(.bottom, Theme.Spacing.l)
            }
        }
    }

    @ViewBuilder private func art(_ shown: Page) -> some View {
        Group {
            switch shown {
            case .formats: FormatsArt(isCurrent: page == .formats)
            case .subtitles: SubtitlesArt(isCurrent: page == .subtitles)
            case .resume: ResumeArt(isCurrent: page == .resume)
            case .privacy: PrivacyArt(isCurrent: page == .privacy)
            }
        }
        .accessibilityHidden(true)
    }

    private func words(_ shown: Page, isCentered: Bool) -> some View {
        VStack(alignment: isCentered ? .center : .leading, spacing: Theme.Spacing.m) {
            Text(shown.title).font(isRoomy ? .system(size: bigTitle, weight: .bold) : .largeTitle.weight(.bold)).foregroundStyle(Theme.Colors.primaryText).accessibilityAddTraits(.isHeader)
            Text(shown.text).font(isRoomy ? .title3 : .body).foregroundStyle(Theme.Colors.secondaryText)
            if shown == .subtitles {
                SubtitleLanguageMenu(preferences: preferences, isProminent: true).padding(.top, Theme.Spacing.xs)
                OnlineConsent(preferences: preferences)
            }
        }
        .multilineTextAlignment(isCentered ? .center : .leading)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: isRoomy ? 600 : 440, alignment: isCentered ? .center : .leading)
        .frame(maxWidth: .infinity, alignment: isCentered ? .center : .leading)
    }

    /// Says what a search sends before the first one happens, with the switch right next to it.
    private struct OnlineConsent: View {
        @Bindable var preferences: Preferences
        var body: some View {
            Toggle(isOn: $preferences.subtitles.searchesOnline) {
                Text("Sends the title and a fingerprint of the file to OpenSubtitles and SubDL. Never the video itself.")
                    .font(.footnote).foregroundStyle(Theme.Colors.secondaryText).multilineTextAlignment(.leading)
            }
            .tint(Theme.Colors.beak)
            .accessibilityLabel("Find Subtitles Online")
        }
    }

    private func footer(isWide: Bool) -> some View {
        VStack(spacing: Theme.Spacing.m) {
            HStack(spacing: 8) {
                ForEach(Page.allCases) { dot in
                    Capsule().fill(dot == page ? AnyShapeStyle(Theme.Colors.beak) : AnyShapeStyle(Theme.Colors.primaryText.opacity(0.18)))
                        .frame(width: dot == page ? 26 : 8, height: 8)
                }
            }
            .animation(Motion.standard, value: page)
            .accessibilityElement()
            .accessibilityLabel("Page \(page.rawValue + 1) of \(Page.allCases.count)")

            VStack(spacing: Theme.Spacing.xs) {
                Button {
                    if let next = page.next { withAnimation(Motion.standard) { page = next } } else { onFinished(.start) }
                } label: {
                    Text(page.next == nil ? "Get Started" : "Continue").frame(maxWidth: .infinity)
                }
                .buttonStyle(PrimaryButtonStyle())
                .accessibilityIdentifier("welcome.next")
                Button("Watch a Short Film First") { onFinished(.sample) }
                    .font(.body.weight(.medium)).foregroundStyle(Theme.Colors.accent)
                    .frame(minHeight: 44).contentShape(Rectangle())
                    .opacity(page.next == nil ? 1 : 0).disabled(page.next != nil).accessibilityHidden(page.next != nil)
                    .accessibilityIdentifier("welcome.sample")
            }
            .frame(maxWidth: 420)
        }
        .padding(.horizontal, Theme.Spacing.xl)
        .padding(.bottom, isWide ? 4 : Theme.Spacing.s)
    }
}

// MARK: - Pictures

/// Every format flies into the beak.
private struct FormatsArt: View {
    private static let names = ["MKV", "MP4", "AVI", "WebM", "MOV", "FLAC", "TS", "WMV", "DTS", "M4V"]
    private static let beat = 0.95, flight = 3.2
    let isCurrent: Bool
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if reduceMotion { scene(at: 40.35) } else {
            TimelineView(.animation(paused: !isCurrent)) { timeline in scene(at: timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: Self.beat * 1000)) }
        }
    }

    private func scene(at time: Double) -> some View {
        Canvas { context, size in
            let radius = min(size.width * 0.21, size.height * 0.30, 200)
            let head = CGPoint(x: size.width / 2 - radius * 1.05, y: size.height * 0.5)
            let mouth = CGPoint(x: head.x + radius * 1.05, y: head.y)
            var open = 0.05
            let newest = Int(time / Self.beat)
            for index in max(0, newest - Int(Self.flight / Self.beat) - 1)...newest {
                let progress = (time - Double(index) * Self.beat) / Self.flight
                guard progress >= 0 else { continue }
                // The beak opens for each one and snaps shut behind it.
                open += 0.36 * Curve.pulse(progress, at: 0.82, for: 0.22)
                guard progress < 1 else { continue }
                let way = progress * progress * (1.6 - 0.6 * progress)
                let wave = sin(Double(index) * 2.4) * size.height * 0.30
                let place = CGPoint(x: Curve.mix(size.width + 60, mouth.x, way), y: mouth.y + wave * pow(1 - progress, 0.8))
                let scale = progress > 0.8 ? 1 - Curve.part(progress, 0.8, 1) * 0.72 : 1
                // They come out of thin air, so nothing looks cut off where the page ends before the screen does.
                let near = Curve.part(size.width - place.x, 34, 90)
                chip(Self.names[index % Self.names.count], at: place, scale: scale, opacity: near * (1 - Curve.part(progress, 0.93, 1)), in: context)
            }
            var bird = context
            bird.translateBy(x: head.x, y: head.y)
            bird.scaleBy(x: radius, y: radius)
            Bird.draw(in: bird, .of(scheme), beak: min(open, 0.42))
        }
        .environment(\.layoutDirection, .leftToRight)
    }

    private func chip(_ name: String, at place: CGPoint, scale: Double, opacity: Double, in context: GraphicsContext) {
        var context = context
        context.opacity = opacity
        context.translateBy(x: place.x, y: place.y)
        context.scaleBy(x: scale, y: scale)
        let text = context.resolve(Text(verbatim: name).font(.system(size: 17, weight: .bold, design: .rounded)).foregroundStyle(Theme.Colors.primaryText))
        let size = text.measure(in: CGSize(width: 200, height: 60))
        let box = CGRect(x: -size.width / 2 - 14, y: -size.height / 2 - 9, width: size.width + 28, height: size.height + 18)
        let shape = Path(roundedRect: box, cornerRadius: box.height / 2, style: .continuous)
        context.fill(shape, with: .color(Theme.Colors.elevated))
        context.stroke(shape, with: .color(Theme.Colors.hairline), lineWidth: 1)
        context.draw(text, at: .zero)
    }
}

/// A film still in a rounded frame, for the pictures on these pages.
private struct Still<Overlay: View>: View {
    let name: String
    @ViewBuilder let overlay: Overlay

    var body: some View {
        Color.black
            .aspectRatio(16 / 9, contentMode: .fit)
            .overlay { Image(name).resizable().scaledToFill() }
            .overlay { overlay }
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous))
            .shadow(color: .black.opacity(0.28), radius: 26, y: 14)
    }
}

/// One line, sung in language after language.
private struct SubtitlesArt: View {
    let isCurrent: Bool
    @State private var index = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private static let songs = [
        ("en", "Leave the light on for me."), ("ar", "اترك الضوء مضاءً لأجلي."), ("fr", "Laisse la lumière allumée."), ("es", "Déjame la luz encendida."), ("tr", "Işığı benim için açık bırak."),
        ("ja", "明かりをつけておいてね。"), ("de", "Lass das Licht für mich an."), ("pt", "Deixa a luz acesa para mim."), ("ko", "불을 켜 두고 기다려 줘."), ("zh", "为我留一盏灯。"), ("ru", "Оставь для меня свет.")
    ]
    /// The language on the screen comes first.
    private static let lines: [String] = {
        let own = Bundle.main.preferredLocalizations.first.map { Locale(identifier: $0).language.languageCode?.identifier } ?? "en"
        return songs.filter { $0.0 == own }.map(\.1) + songs.filter { $0.0 != own }.map(\.1)
    }()

    var body: some View {
        Still(name: "WelcomeHarbour") {
            ZStack(alignment: .bottom) {
                LinearGradient(colors: [.clear, .black.opacity(0.45)], startPoint: .center, endPoint: .bottom)
                Text(verbatim: Self.lines[index])
                    .font(.title3.weight(.semibold)).foregroundStyle(.white).shadow(color: .black, radius: 3, y: 1)
                    .lineLimit(1).minimumScaleFactor(0.6)
                    .padding(.horizontal, 16).padding(.bottom, 16)
                    .id(index)
                    .transition(reduceMotion ? .opacity : .push(from: .bottom).combined(with: .opacity))
            }
        }
        .overlay(alignment: .topLeading) {
            MerulaMark(isAlive: isCurrent).frame(width: 96).offset(x: 18, y: -52)
        }
        .padding(.top, 52)
        .frame(maxHeight: .infinity)
        .environment(\.layoutDirection, .leftToRight)
        .task(id: isCurrent) {
            while isCurrent, !Task.isCancelled {
                try? await Task.sleep(for: .seconds(2.1))
                guard !Task.isCancelled else { return }
                withAnimation(Motion.standard) { index = (index + 1) % Self.lines.count }
            }
        }
    }
}

/// A finger finds the moment, the film closes, and comes back at the same second.
private struct ResumeArt: View {
    let isCurrent: Bool
    @State private var start = Date()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private static let duration = 6240.0

    var body: some View {
        Group {
            if reduceMotion { scene(at: 3.4) } else {
                TimelineView(.animation(paused: !isCurrent)) { timeline in scene(at: max(0, timeline.date.timeIntervalSince(start)).truncatingRemainder(dividingBy: 6.2)) }
            }
        }
        .frame(maxHeight: .infinity)
        .environment(\.layoutDirection, .leftToRight)
        .onChange(of: isCurrent) { _, now in if now { start = Date() } }
    }

    private func scene(at t: Double) -> some View {
        let moment = Curve.mix(0.18, 0.64, Curve.inOut(Curve.part(t, 0.7, 2.1)))
        let touch = Curve.part(t, 0.3, 0.6) * (1 - Curve.part(t, 2.2, 2.45))
        let closed = Curve.inOut(Curve.part(t, 2.6, 3.0)) * (1 - Curve.inOut(Curve.part(t, 5.4, 5.9)))
        return Still(name: "WelcomeCaravan") {
            ZStack {
                Color.black.opacity(0.62 * closed)
                VStack {
                    Spacer()
                    GeometryReader { proxy in
                        Capsule().fill(.white.opacity(0.35))
                            .overlay(alignment: .leading) { Capsule().fill(Theme.Colors.beak).frame(width: proxy.size.width * moment) }
                            .overlay(alignment: .leading) {
                                Circle().fill(.white.opacity(0.35)).frame(width: 54, height: 54).overlay { Circle().stroke(.white.opacity(0.8), lineWidth: 1.5) }
                                    .scaleEffect(0.7 + 0.3 * touch).opacity(touch).offset(x: proxy.size.width * moment - 27)
                            }
                    }
                    .frame(height: 6)
                    .padding(.horizontal, 20).padding(.bottom, 22)
                }
                Text(verbatim: TimeText.clock(Self.duration * moment, reference: Self.duration))
                    .font(.title2.weight(.bold)).monospacedDigit().foregroundStyle(.white).shadow(color: .black.opacity(0.6), radius: 6)
                    .opacity(touch)
                Label { Text(verbatim: TimeText.clock(Self.duration * moment, reference: Self.duration)).monospacedDigit() } icon: { Image(systemName: "play.fill") }
                    .font(.headline).foregroundStyle(Theme.Colors.onAccent)
                    .padding(.horizontal, 22).frame(height: 50).background(Theme.Colors.beak, in: Capsule())
                    .scaleEffect(max(0.01, Curve.back(closed, 1.2))).opacity(closed)
            }
        }
    }
}

/// Three things this app does not have, crossed out one by one.
private struct PrivacyArt: View {
    let isCurrent: Bool
    @State private var crossed = 0
    @Environment(\.horizontalSizeClass) private var widthClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: Theme.Spacing.xl) {
            MerulaMark(isAlive: isCurrent).frame(maxWidth: widthClass == .regular ? 340 : 230)
            HStack(spacing: 10) {
                ForEach(Array(["Ads", "Account", "Tracking"].enumerated()), id: \.offset) { index, name in
                    Text(LocalizedStringKey(name))
                        .font(.headline).foregroundStyle(Theme.Colors.primaryText.opacity(crossed > index ? 0.45 : 1))
                        .lineLimit(1).minimumScaleFactor(0.7)
                        .overlay { Capsule().fill(Theme.Colors.beak).frame(height: 4).scaleEffect(x: crossed > index ? 1.14 : 0, anchor: .leading) }
                        .padding(.horizontal, 16).frame(minHeight: 44)
                        .background(Theme.Colors.elevated, in: Capsule())
                        .overlay { Capsule().strokeBorder(Theme.Colors.hairline, lineWidth: 1) }
                }
            }
        }
        .frame(maxHeight: .infinity)
        .task(id: isCurrent) {
            guard isCurrent, !reduceMotion else { return crossed = reduceMotion ? 3 : 0 }
            crossed = 0
            for step in 1...3 {
                try? await Task.sleep(for: .milliseconds(step == 1 ? 600 : 330))
                guard !Task.isCancelled else { return }
                withAnimation(Motion.standard) { crossed = step }
            }
        }
    }
}
