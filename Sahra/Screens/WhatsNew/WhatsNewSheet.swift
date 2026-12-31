import SwiftUI

/// What changed, once after every update. Rewritten for each version: a row for everything people will notice, at most four, and all small
/// repairs together in the last one. Says the same as "What's New" on the App Store. The rules are in docs/ROUTINE.md.
enum WhatsNew {
    /// The version these rows are about. A test fails when it is not the version of the app.
    static let version = "1.1"

    struct Row: Identifiable {
        let symbol: String
        let title: LocalizedStringResource
        let text: LocalizedStringResource
        var id: String { symbol }
    }

    static let rows = [
        Row(symbol: "bolt.fill", title: "Barq is here", text: "Send a film to any phone, subtitles included, and receive films straight into your library. You’ll find it in Settings."),
        Row(symbol: "hand.tap.fill", title: "One tap in the middle", text: "Tap where the play button sits to pause or go on, without waiting for the controls."),
        Row(symbol: "magnifyingglass", title: "Search beyond your library", text: "Show Search a folder once, like iCloud Drive, and it finds the films in there too. One tap adds and plays."),
        Row(symbol: "sparkles", title: "Polishing up the app to the perfect experience", text: "Small repairs and clearer words, all over the place."),
    ]
}

struct WhatsNewSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            WhatsNewList()
            Button { dismiss() } label: { Text("Continue").frame(maxWidth: .infinity) }
                .buttonStyle(PrimaryButtonStyle())
                .frame(maxWidth: 420)
                .padding(.horizontal, Theme.Spacing.xl)
                .padding(.vertical, Theme.Spacing.l)
                .accessibilityIdentifier("news.continue")
        }
        .screenBackground()
    }
}

/// Also under Settings, About.
struct WhatsNewList: View {
    @State private var isShown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .headline) private var circle = 46.0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                VStack(spacing: Theme.Spacing.m) {
                    MerulaMark(isAlive: true).frame(width: 118)
                    Text("What’s New").font(.largeTitle.weight(.bold)).foregroundStyle(Theme.Colors.primaryText).accessibilityAddTraits(.isHeader)
                    Text("Version \(WhatsNew.version)").font(.subheadline.weight(.medium)).foregroundStyle(Theme.Colors.secondaryText)
                }
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(.top, 36)
                .padding(.bottom, Theme.Spacing.s)
                ForEach(Array(WhatsNew.rows.enumerated()), id: \.element.id) { index, row in
                    HStack(alignment: .top, spacing: 16) {
                        // The first one is the reason for this version.
                        Image(systemName: row.symbol).font(.headline).foregroundStyle(index == 0 ? Theme.Colors.onAccent : Theme.Colors.accent)
                            .frame(width: circle, height: circle)
                            .background(index == 0 ? Theme.Colors.beak : Theme.Colors.secondaryBackground, in: Circle())
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(row.title).font(.headline).foregroundStyle(Theme.Colors.primaryText)
                            Text(row.text).font(.subheadline).foregroundStyle(Theme.Colors.secondaryText)
                        }
                        .fixedSize(horizontal: false, vertical: true)
                    }
                    .accessibilityElement(children: .combine)
                    .opacity(isShown ? 1 : 0)
                    .offset(y: isShown || reduceMotion ? 0 : 22)
                    .animation(reduceMotion ? Motion.fade : Motion.scene.delay(0.12 + Double(index) * 0.08), value: isShown)
                }
            }
            .frame(maxWidth: 520)
            .padding(.horizontal, 28)
            .padding(.bottom, Theme.Spacing.l)
            .frame(maxWidth: .infinity)
        }
        .scrollBounceBehavior(.basedOnSize)
        .screenBackground()
        .onAppear { isShown = true }
    }
}
