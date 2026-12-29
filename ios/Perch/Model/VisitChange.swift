import Foundation

/// One edit to a visit, encoded the way the server expects it.
enum VisitChange: Encodable {
    case favorite(Bool)
    case species(Species)
    case notABird
    case restore

    private enum CodingKeys: String, CodingKey {
        case favorite, correction, excluded
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .favorite(let isFavorite):
            try container.encode(isFavorite, forKey: .favorite)
        case .species(let species):
            try container.encode(species.commonName, forKey: .correction)
            try container.encode(false, forKey: .excluded)
        case .notABird:
            try container.encode(true, forKey: .excluded)
        case .restore:
            try container.encodeNil(forKey: .correction)
            try container.encode(false, forKey: .excluded)
        }
    }
}
