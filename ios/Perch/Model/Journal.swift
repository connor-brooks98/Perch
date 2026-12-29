import Foundation

/// The feeder's data, and the newest copy of every visit seen so far.
@Observable
final class Journal {
    let server: PerchServer

    /// Changes when screens should load again: a bird was re-identified, or the app reopened.
    private(set) var revision = 0
    /// Changes when a visit joins or leaves Favorites.
    private(set) var favoritesRevision = 0
    private var newest: [Int: Visit] = [:]

    init(server: PerchServer) {
        self.server = server
    }

    /// The newest known copy of a visit, so every screen agrees whichever one loaded last.
    func latest(_ visit: Visit) -> Visit {
        newest[visit.id] ?? visit
    }

    /// Visits to show in a list, without those marked "not a bird".
    func visible(_ visits: [Visit]) -> [Visit] {
        visits.map(latest).filter { !$0.excluded }
    }

    func update(_ visit: Visit, with change: VisitChange) async throws {
        remember([try await server.update(visit, with: change)])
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
        remember(today.recent)
        return today
    }

    func visits(cursor: String? = nil, favorite: Bool = false, day: Date? = nil) async throws -> VisitPage {
        let page = try await server.visits(cursor: cursor, favorite: favorite, day: day)
        remember(page.detections)
        return page
    }

    func bird(key: String, cursor: String? = nil) async throws -> BirdProfile {
        let bird = try await server.bird(key: key, cursor: cursor)
        remember(bird.gallery)
        return bird
    }

    /// Fresh server data replaces earlier copies, so changes from another phone show up.
    func remember(_ visits: [Visit]) {
        for visit in visits where newest[visit.id] != visit { newest[visit.id] = visit }
    }
}
