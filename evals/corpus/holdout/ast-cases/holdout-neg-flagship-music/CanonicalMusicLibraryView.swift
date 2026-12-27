import SwiftUI

struct AlbumItem: Identifiable {
    let id: UUID
    let title: String
    let artist: String
}

struct CanonicalMusicLibraryView: View {
    let albums: [AlbumItem]
    @State private var query = ""

    private var matchingAlbums: [AlbumItem] {
        guard !query.isEmpty else { return albums }
        return albums.filter { $0.title.localizedCaseInsensitiveContains(query) }
    }

    var body: some View {
        NavigationStack {
            List(matchingAlbums) { album in
                HStack(alignment: .top, spacing: 12) {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(.secondary.opacity(0.2))
                        .frame(width: 48, height: 48)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(album.title)
                            .font(.headline)
                        Text(album.artist)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            .listStyle(.insetGrouped)
            .searchable(text: $query)
            .overlay {
                if matchingAlbums.isEmpty {
                    ContentUnavailableView.search(text: query)
                }
            }
            .safeAreaInset(edge: .bottom) {
                GlassEffectContainer {
                    HStack {
                        Button("Play", systemImage: "play") {}
                            .glassEffect()
                        Button("Next", systemImage: "forward") {}
                            .glassEffect()
                    }
                }
            }
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Add", systemImage: "plus") {}
                }
            }
        }
    }
}

#Preview {
    CanonicalMusicLibraryView(albums: [])
}
