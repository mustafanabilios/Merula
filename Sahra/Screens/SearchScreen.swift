import SahraCore
import SwiftData
import SwiftUI

/// Finds titles in the library first, then films in the folders that search may look into, and leads to Apple's file browser for the rest.
struct SearchScreen: View {
    @Environment(AppModel.self) private var model
    @Environment(LibraryStore.self) private var library
    @Environment(PlaybackCenter.self) private var player
    @Query(sort: \MediaItem.addedAt, order: .reverse) private var everything: [MediaItem]
    @State private var text = ""
    @State private var picker: Picker?
    /// The film that is on its way into the library.
    @State private var opening: URL?

    private enum Picker { case place, film }
    private var files: FileSearch { model.files }
    private var isEmpty: Bool { text.trimmingCharacters(in: .whitespaces).isEmpty }

    private var results: [MediaItem] {
        let words = FilenameParser.normalized(text).split(separator: " ")
        guard !words.isEmpty else { return [] }
        return everything.filter { item in
            let haystack = FilenameParser.normalized([item.title, item.seriesName, item.artist, item.album, item.fileName].compactMap { $0 }.joined(separator: " "))
            return words.allSatisfy { haystack.contains($0) }
        }
    }

    var body: some View {
        let results = results
        let hits = isEmpty ? [] : files.hits(for: text, without: Set(everything.map { FileSearch.mark($0.fileName, $0.fileSize) }))
        NavigationStack {
            Group { if isEmpty { start } else { found(results, hits) } }
                .screenBackground()
                .navigationTitle("Search")
                .searchable(text: $text, placement: Self.placement, prompt: Text("Films, series, music"))
        }
        .task { await files.refresh() }
        .fileImporter(isPresented: Binding(get: { picker != nil }, set: { if !$0 { picker = nil } }),
                      allowedContentTypes: picker == .place ? [.folder] : MediaTypes.importable, allowsMultipleSelection: picker != .place) { [picker] result in
            guard case .success(let urls) = result, let first = urls.first else { return }
            Task {
                if picker == .place {
                    if await !files.add(first) { library.problem = .unreadable(first.lastPathComponent) }
                } else if let item = await library.add(urls).first { player.play(item) }
            }
        }
    }

    /// iOS 26 turns the tab bar into the search field. Before and after it, the field would hide under the title until somebody pulls.
    private static var placement: SearchFieldPlacement {
        if #available(iOS 27, *) { .navigationBarDrawer(displayMode: .always) } else if #available(iOS 26, *) { .automatic } else { .navigationBarDrawer(displayMode: .always) }
    }

    // MARK: Before typing

    private var start: some View {
        CenteredScroll {
            VStack(spacing: Theme.Spacing.xl) {
                VStack(spacing: Theme.Spacing.m) {
                    Image(systemName: "magnifyingglass").font(.system(size: 44, weight: .medium)).foregroundStyle(Theme.Colors.secondaryText).accessibilityHidden(true)
                    Text("Find anything in your library").font(.title2.weight(.bold)).foregroundStyle(Theme.Colors.primaryText)
                    Text("Search by title, series, singer or file name.").font(.subheadline).foregroundStyle(Theme.Colors.secondaryText)
                }
                .multilineTextAlignment(.center)
                VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                    Text("Search your files too").font(.headline).foregroundStyle(Theme.Colors.primaryText).accessibilityAddTraits(.isHeader)
                    Text("Choose a folder once, like iCloud Drive or Downloads. From then on, the films in it turn up here, and one tap plays them.")
                        .font(.subheadline).foregroundStyle(Theme.Colors.secondaryText)
                    ForEach(files.places) { place in
                        HStack(spacing: Theme.Spacing.m) {
                            Image(systemName: "folder.fill").foregroundStyle(Theme.Colors.accent)
                            Text(place.name).font(.body.weight(.medium)).foregroundStyle(Theme.Colors.primaryText).lineLimit(1)
                            Spacer(minLength: 0)
                            Button { withAnimation(Motion.standard) { files.remove(place) } } label: {
                                Image(systemName: "xmark").font(.footnote.weight(.semibold)).foregroundStyle(Theme.Colors.secondaryText).frame(width: 44, height: 44).contentShape(Rectangle())
                            }
                            .accessibilityLabel("Stop searching in \(place.name)")
                        }
                        .padding(.leading, 14)
                        .background(Theme.Colors.background, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    Button { picker = .place } label: { Label(files.places.isEmpty ? "Choose a Folder" : "Another Folder", systemImage: "folder.badge.plus").frame(maxWidth: .infinity) }
                        .buttonStyle(PrimaryButtonStyle())
                        .accessibilityIdentifier("search.place")
                    filesApp
                }
                .fixedSize(horizontal: false, vertical: true)
                .padding(Theme.Spacing.l)
                .background(Theme.Colors.elevated, in: RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous))
            }
            .frame(maxWidth: 480)
            .padding(Theme.Spacing.l)
        }
    }

    /// Apple's own browser sees everything, and has a search of its own.
    private var filesApp: some View {
        Button { picker = .film } label: {
            Label("Look in the Files App", systemImage: "arrow.up.forward.square").font(.body.weight(.medium)).foregroundStyle(Theme.Colors.accent)
                .frame(maxWidth: .infinity, minHeight: 44).contentShape(Rectangle())
        }
        .accessibilityIdentifier("search.files")
    }

    // MARK: Results

    private func found(_ results: [MediaItem], _ hits: [FileSearch.Hit]) -> some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: Theme.Spacing.m) {
                if !results.isEmpty {
                    if !hits.isEmpty { header("In Your Library") }
                    MediaCollection(items: results, usesGrid: false) { player.play($0, among: Shelf.neighbours(of: $0, in: results)) }
                }
                if !hits.isEmpty {
                    header("In Your Files").padding(.top, results.isEmpty ? 0 : Theme.Spacing.m)
                    LazyVStack(spacing: 0) { ForEach(hits.prefix(100)) { hit in HitRow(hit: hit, isOpening: opening == hit.url) { open(hit) } } }
                }
                if results.isEmpty && hits.isEmpty {
                    if files.isReading {
                        ProgressView().frame(maxWidth: .infinity).padding(.vertical, 60)
                    } else {
                        ContentUnavailableView.search(text: text).padding(.vertical, Theme.Spacing.l)
                    }
                }
                filesApp
                if files.places.isEmpty {
                    Button { picker = .place } label: {
                        Label("Search a Folder Too", systemImage: "folder.badge.plus").font(.body.weight(.medium)).foregroundStyle(Theme.Colors.accent)
                            .frame(maxWidth: .infinity, minHeight: 44).contentShape(Rectangle())
                    }
                }
            }
            .padding(.horizontal, Theme.Spacing.l)
            .padding(.bottom, Theme.Spacing.xl)
        }
        .scrollDismissesKeyboard(.immediately)
    }

    private func header(_ title: LocalizedStringKey) -> some View {
        Text(title).font(Theme.Fonts.section).foregroundStyle(Theme.Colors.primaryText).accessibilityAddTraits(.isHeader)
    }

    /// Into the library and onto the screen, in one tap.
    private func open(_ hit: FileSearch.Hit) {
        guard opening == nil else { return }
        opening = hit.url
        Task {
            let lease = await files.open(hit)
            if let item = await library.add([hit.url]).first { player.play(item) } else if library.problem == nil { library.problem = .unreadable(hit.name) }
            withExtendedLifetime(lease) { opening = nil }
        }
    }
}

private struct HitRow: View {
    let hit: FileSearch.Hit
    let isOpening: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Theme.Spacing.m) {
                Image(systemName: MediaExtensions.audio.contains(hit.url.pathExtension.lowercased()) ? "music.note" : "film")
                    .font(.title3).foregroundStyle(Theme.Colors.secondaryText)
                    .frame(width: 62, height: 44)
                    .background(Theme.Colors.artwork, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                VStack(alignment: .leading, spacing: 3) {
                    Text(hit.name).font(.body.weight(.medium)).foregroundStyle(Theme.Colors.primaryText).lineLimit(2)
                    Text([hit.folder, hit.size.formatted(.byteCount(style: .file))].joined(separator: "  ·  "))
                        .font(Theme.Fonts.detail).foregroundStyle(Theme.Colors.secondaryText).lineLimit(1).truncationMode(.middle)
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                Group { if isOpening { ProgressView() } else { Image(systemName: "play.circle").font(.title3).foregroundStyle(Theme.Colors.accent) } }.frame(width: 32)
            }
            .padding(.vertical, 8)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle(scale: 0.99))
        .accessibilityElement(children: .combine)
        .accessibilityHint("Adds it to your library and plays it")
        .accessibilityIdentifier("hit.\(hit.name)")
    }
}
