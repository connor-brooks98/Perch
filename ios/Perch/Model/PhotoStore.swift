import SwiftUI

/// Decoded photos, kept in memory while there is room.
final class PhotoStore {
    static let shared = PhotoStore()
    private let cache = NSCache<NSString, UIImage>()

    func cached(_ path: String) -> UIImage? {
        cache.object(forKey: path as NSString)
    }

    func load(_ path: String, from server: PerchServer) async throws -> UIImage? {
        if let image = cached(path) { return image }
        let data = try await server.photo(path)
        guard let image = await UIImage(data: data)?.byPreparingForDisplay() else { return nil }
        cache.setObject(image, forKey: path as NSString)
        return image
    }

    func clear() {
        cache.removeAllObjects()
    }
}
