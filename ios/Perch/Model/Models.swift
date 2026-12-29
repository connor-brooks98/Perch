import Foundation

struct Species: Codable, Hashable {
    let commonName: String
    let scientific: String?
}

/// One bird visit, as returned by the Perch server.
struct Visit: Codable, Hashable, Identifiable {
    let id: Int
    let capturedAt: Date
    let thumbnail: String
    let displayImage: String?
    let confidence: Double
    let favorite: Bool
    let excluded: Bool
    let corrected: Bool
    let originalSpecies: Species
    let effectiveSpecies: Species
    let speciesKey: String
    let isFirstVisit: Bool?

    var name: String { effectiveSpecies.commonName }
    var photo: String { displayImage ?? thumbnail }
}

struct VisitPage: Decodable {
    let detections: [Visit]
    let nextCursor: String?
}

struct Today: Decodable {
    let latest: Visit?
    let visitsToday: Int
    let speciesToday: Int
    let busiestHour: Int?
    let hourlyActivity: [Int]
    let recent: [Visit]
}

struct Bird: Decodable, Hashable, Identifiable {
    let speciesKey: String
    let commonName: String
    let scientific: String?
    let visits: Int
    let firstSeen: Date
    let lastSeen: Date
    let thumbnail: String
    let isNew: Bool

    var id: String { speciesKey }
}

struct BirdList: Decodable {
    let species: [Bird]
}

struct BirdProfile: Decodable {
    let commonName: String
    let scientific: String?
    let visits: Int
    let firstSeen: Date
    let lastSeen: Date
    let busiestHours: [Int]
    let cover: Visit
    let gallery: [Visit]
    let nextCursor: String?
    let enrichment: Enrichment
}

/// Background reading about a species, gathered by the server.
struct Enrichment: Decodable {
    struct Sources: Decodable {
        let inaturalist: URL?
        let wikipedia: URL?
    }

    struct ReferenceImage: Decodable {
        let src: String
        let creator: String
        let license: String
        let source: URL?
    }

    let status: String
    let introduction: String?
    let sources: Sources
    let referenceImage: ReferenceImage?

    var isPending: Bool { status == "pending" }
}

struct TaxonList: Decodable {
    let taxa: [Species]
}
