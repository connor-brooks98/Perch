import SwiftUI

struct FavoritesView: View {
    @Environment(Journal.self) private var journal
    @State private var pager = VisitPager()

    var body: some View {
        ScrollView {
            VisitGrid(pager: pager, columns: 2, showsNames: true, fetch: fetch, isIncluded: \.favorite)
                .padding()
        }
        .overlay {
            if !pager.hasLoaded {
                if let error = pager.error {
                    LoadFailure(error: error) { Task { await pager.reload(fetch) } }
                } else {
                    ProgressView()
                }
            } else if !pager.hasMore, !journal.visible(pager.visits).contains(where: \.favorite) {
                ContentUnavailableView(
                    "No Favorites",
                    systemImage: "heart",
                    description: Text("Tap the heart on a visit to keep it here.")
                )
            }
        }
        .navigationTitle("Favorites")
        .refreshable { await pager.reload(fetch) }
        .task(id: [journal.revision, journal.favoritesRevision]) { await pager.reload(fetch) }
    }

    private func fetch(_ cursor: String?) async throws -> VisitPage {
        try await journal.visits(cursor: cursor, favorite: true)
    }
}
