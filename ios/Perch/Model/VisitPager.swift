import Foundation

/// Loads a long list of visits one page at a time.
@Observable
final class VisitPager {
    private(set) var visits: [Visit] = []
    private(set) var error: Error?
    private(set) var hasLoaded = false
    private var nextCursor: String?
    private var isLoading = false

    var hasMore: Bool { nextCursor != nil }

    func start(with page: VisitPage) {
        visits = page.detections
        nextCursor = page.nextCursor
        error = nil
        hasLoaded = true
    }

    func reload(_ fetch: (String?) async throws -> VisitPage) async {
        do {
            start(with: try await fetch(nil))
        } catch {
            if !Task.isCancelled { self.error = error }
        }
    }

    func loadMore(_ fetch: (String?) async throws -> VisitPage) async {
        guard let cursor = nextCursor, !isLoading else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            let page = try await fetch(cursor)
            // The list may have been reloaded while this page was on its way.
            guard cursor == nextCursor else { return }
            visits += page.detections
            nextCursor = page.nextCursor
            error = nil
        } catch {
            if !Task.isCancelled { self.error = error }
        }
    }
}
