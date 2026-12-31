import BarqKit
import SwiftData
import SwiftUI

/// The library, to choose from: what should go to the other phone?
struct FilmPicker: View {
    @Environment(LibraryStore.self) private var library
    @Environment(\.dismiss) private var dismiss
    @Environment(\.horizontalSizeClass) private var widthClass
    @Query(sort: \MediaItem.addedAt, order: .reverse) private var everything: [MediaItem]
    /// In the order they were tapped.
    @State private var chosen: [UUID] = []
    @State private var text = ""
    @State private var isPacking = false
    @ScaledMetric(relativeTo: .body) private var compactWidth = 158.0

    private var films: [MediaItem] {
        let films = everything.filter(\.canTravel)
        let wanted = text.trimmingCharacters(in: .whitespaces)
        return wanted.isEmpty ? films : films.filter { "\($0.headline) \($0.title) \($0.fileName)".localizedStandardContains(wanted) }
    }

    var body: some View {
        let films = films
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: widthClass == .regular ? 200 : compactWidth), spacing: 14, alignment: .top)], spacing: 22) {
                    ForEach(films) { film in cell(film) }
                }
                .padding(Theme.Spacing.l)
            }
            .overlay {
                if films.isEmpty {
                    if text.isEmpty { ContentUnavailableView("Nothing here yet", systemImage: "film.stack", description: Text("Videos you add appear here on their own.")) } else { ContentUnavailableView.search(text: text) }
                }
            }
            .safeAreaInset(edge: .bottom) { if !chosen.isEmpty { next.transition(.move(edge: .bottom).combined(with: .opacity)) } }
            .animation(Motion.standard, value: chosen.isEmpty)
            .screenBackground()
            .navigationTitle("My Films")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $text, prompt: Text("Films, series, music"))
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
        .sensoryFeedback(.selection, trigger: chosen)
        .importAlert(Bindable(library).problem)
    }

    private func cell(_ film: MediaItem) -> some View {
        let isChosen = chosen.contains(film.id)
        return Button {
            if isChosen { chosen.removeAll { $0 == film.id } } else { chosen.append(film.id) }
        } label: {
            VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                Artwork(item: film).aspectRatio(16 / 9, contentMode: .fit)
                    .overlay(alignment: .topTrailing) {
                        Image(systemName: isChosen ? "checkmark.circle.fill" : "circle")
                            .font(.title2).foregroundStyle(isChosen ? Theme.Colors.onAccent : .white, isChosen ? Theme.Colors.beak : .black.opacity(0.4)).padding(8)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.thumbnail, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: Theme.Radius.thumbnail, style: .continuous)
                            .strokeBorder(isChosen ? Theme.Colors.beak : Theme.Colors.hairline, lineWidth: isChosen ? 3 : 0.5)
                    }
                VStack(alignment: .leading, spacing: 2) {
                    Text(film.headline).font(Theme.Fonts.itemTitle).foregroundStyle(Theme.Colors.primaryText).lineLimit(2)
                    Text([film.caption, film.fileSize > 0 ? film.fileSize.formatted(.byteCount(style: .file)) : nil].compactMap { $0 }.joined(separator: "  ·  "))
                        .font(Theme.Fonts.detail).foregroundStyle(Theme.Colors.secondaryText).lineLimit(1)
                }
                .multilineTextAlignment(.leading)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(film.spokenLabel)
        .accessibilityAddTraits(isChosen ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier("pick.\(film.fileName)")
    }

    private var next: some View {
        let films = chosen.compactMap { id in everything.first { $0.id == id } }
        let size = films.reduce(0) { $0 + $1.fileSize }
        return Button {
            isPacking = true
            Task {
                let parcels = await BarqDoor.pack(films, from: library)
                if parcels.isEmpty { isPacking = false } else { BarqHost.shared.choose(parcels) }
            }
        } label: {
            HStack(spacing: 10) {
                if isPacking { ProgressView().tint(Theme.Colors.onAccent) } else { Text("Next") }
                Text(verbatim: "\(films.count.formatted()) · \(size.formatted(.byteCount(style: .file)))").fontWeight(.regular).monospacedDigit()
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(PrimaryButtonStyle())
        .disabled(isPacking)
        .frame(maxWidth: 420)
        .padding(.horizontal, Theme.Spacing.xl)
        .padding(.bottom, Theme.Spacing.s)
        .accessibilityIdentifier("pick.next")
    }
}
