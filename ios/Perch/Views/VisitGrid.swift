import SwiftUI

/// A photo wall of visits that keeps loading as you scroll.
struct VisitGrid: View {
    let pager: VisitPager
    let columns: Int
    var showsNames = false
    let fetch: (String?) async throws -> VisitPage
    var isIncluded: (Visit) -> Bool = { _ in true }

    @Environment(Journal.self) private var journal
    @Environment(\.dynamicTypeSize) private var typeSize

    private var spacing: Double { showsNames ? 16 : 4 }

    var body: some View {
        LazyVGrid(
            columns: Array(repeating: GridItem(.flexible(), spacing: spacing), count: columns),
            spacing: showsNames ? 24 : spacing
        ) {
            ForEach(journal.visible(pager.visits).filter(isIncluded)) { visit in
                VisitLink(visit: visit) { tile(visit) }
            }
        }
        if pager.hasMore {
            MoreVisits(pager: pager, fetch: fetch)
        }
    }

    private func tile(_ visit: Visit) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Photo(path: visit.thumbnail)
                .aspectRatio(1, contentMode: .fit)
                .overlay(alignment: .bottomLeading) {
                    if visit.favorite, !showsNames {
                        Image(systemName: "heart.fill")
                            .font(.footnote)
                            .foregroundStyle(.white)
                            .shadow(radius: 3)
                            .padding(8)
                    }
                }
                .clipShape(.rect(cornerRadius: showsNames ? 20 : 10))
            if showsNames {
                Text(visit.name)
                    .font(.headline)
                    .lineLimit(typeSize.isAccessibilitySize ? 3 : 1)
                    .padding(.top, 6)
                Text(visit.capturedAt, format: .dateTime.month().day().hour().minute())
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(visit.name), \(visit.capturedAt.formatted(date: .abbreviated, time: .shortened))")
        .accessibilityValue(visit.favorite ? Text("Favorite") : Text(""))
    }
}

/// Fetches the next page when it scrolls into view.
struct MoreVisits: View {
    let pager: VisitPager
    let fetch: (String?) async throws -> VisitPage

    var body: some View {
        Group {
            if pager.error != nil {
                Button("Load More") { Task { await pager.loadMore(fetch) } }
            } else {
                ProgressView()
                    .id(pager.visits.count)
                    .task(id: pager.visits.count) { await pager.loadMore(fetch) }
            }
        }
        .frame(maxWidth: .infinity, minHeight: 60)
    }
}
