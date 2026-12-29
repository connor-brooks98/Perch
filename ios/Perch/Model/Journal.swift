import Foundation

/// The feeder's data, plus any edits made since each screen last loaded.
@Observable
final class Journal {
    let server: PerchServer

    /// Changes when screens should load again: a bird was re-identified, or the app reopened.
    private(set) var revision = 0
    /// Changes when a visit joins or leaves Favorites.
    private(set) var favoritesRevision = 0
    private var edited: [Int: Visit] = [:]

    init(server: PerchServer) {
        self.server = server
    }

    /// The newest known copy of a visit, so every screen agrees after an edit.
    func latest(_ visit: Visit) -> Visit {
        edited[visit.id] ?? visit
    }

    /// Visits to show in a list, without those marked "not a bird".
    func visible(_ visits: [Visit]) -> [Visit] {
        visits.map(latest).filter { !$0.excluded }
    }

    func update(_ visit: Visit, with change: VisitChange) async throws {
        edited[visit.id] = try await server.update(visit, with: change)
        if case .favorite = change {
            favoritesRevision += 1
        } else {
            refresh()
        }
    }

    func refresh() {
        revision += 1
    }

    // MARK: Loading

    func today() async throws -> Today {
        let today = try await server.today()
        forgetEdits(in: today.recent)
        return today
    }

    func visits(cursor: String? = nil, favorite: Bool = false, day: Date? = nil) async throws -> VisitPage {
        let page = try await server.visits(cursor: cursor, favorite: favorite, day: day)
        forgetEdits(in: page.detections)
        return page
    }

    func bird(key: String, cursor: String? = nil) async throws -> BirdProfile {
        let bird = try await server.bird(key: key, cursor: cursor)
        forgetEdits(in: bird.gallery)
        return bird
    }

    /// Fresh server data wins over earlier edits, so changes from another phone show up.
    private func forgetEdits(in visits: [Visit]) {
        for visit in visits { edited[visit.id] = nil }
    }
}
