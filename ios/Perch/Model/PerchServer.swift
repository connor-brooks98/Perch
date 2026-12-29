import Foundation

enum PerchError: LocalizedError {
    case badAddress, unauthorized, notPerch, server(Int)

    var errorDescription: String? {
        switch self {
        case .badAddress: "That address doesn’t look right."
        case .unauthorized: "The username or password is incorrect."
        case .notPerch: "That address didn’t answer like a Perch server."
        case .server(503): "The feeder is busy. Try again in a moment."
        case .server: "The feeder had a problem. Try again."
        }
    }
}

/// Where the feeder lives and how to sign in to it.
struct PerchServer: Codable, Hashable {
    let address: URL
    let username: String
    let password: String

    /// Photos may be reused from disk for as long as the server allows.
    private static let urlSession: URLSession = {
        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForRequest = 15
        configuration.urlCache = URLCache(memoryCapacity: 32_000_000, diskCapacity: 500_000_000)
        return URLSession(configuration: configuration)
    }()

    static func forgetCachedPhotos() {
        urlSession.configuration.urlCache?.removeAllCachedResponses()
    }

    /// Accepts what people type, such as "birdfeeder.local:8080".
    /// Home-network names use HTTP. Everything else must use HTTPS.
    static func address(from text: String) throws -> URL {
        var text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        while text.hasSuffix("/") { text.removeLast() }
        if !text.contains("://") {
            let host = text.prefix { $0 != ":" && $0 != "/" }
            let isLocal = host.hasSuffix(".local") || !host.contains(".")
                || host.allSatisfy { $0.isNumber || $0 == "." }
            text = (isLocal ? "http://" : "https://") + text
        }
        guard let url = URL(string: text), url.host()?.isEmpty == false,
              url.scheme == "http" || url.scheme == "https"
        else { throw PerchError.badAddress }
        return url
    }

    // MARK: Endpoints

    func today() async throws -> Today {
        try await get("api/today")
    }

    func visits(cursor: String? = nil, favorite: Bool = false, day: Date? = nil) async throws -> VisitPage {
        try await get("api/detections", query: [
            "cursor": cursor,
            "favorite": favorite ? "true" : nil,
            "date": day?.formatted(.iso8601.year().month().day().dateSeparator(.dash).timeZoneFree),
        ])
    }

    func birds() async throws -> [Bird] {
        let list: BirdList = try await get("api/species")
        return list.species
    }

    func bird(key: String, cursor: String? = nil) async throws -> BirdProfile {
        let encoded = key.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? key
        return try await get("api/species/\(encoded)", query: ["cursor": cursor])
    }

    func searchCatalog(_ text: String) async throws -> [Species] {
        let list: TaxonList = try await get("api/taxa", query: ["q": text])
        return list.taxa
    }

    func update(_ visit: Visit, with change: VisitChange) async throws -> Visit {
        var request = try request("api/detections/\(visit.id)")
        request.httpMethod = "PATCH"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(change)
        return try await decode(request)
    }

    func photo(_ path: String) async throws -> Data {
        try await send(request(path.hasPrefix("/") ? String(path.dropFirst()) : path))
    }

    // MARK: Transport

    static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }()

    private func get<Value: Decodable>(_ path: String, query: [String: String?] = [:]) async throws -> Value {
        var request = try request(path, query: query)
        request.cachePolicy = .reloadIgnoringLocalCacheData
        return try await decode(request)
    }

    private func decode<Value: Decodable>(_ request: URLRequest) async throws -> Value {
        let data = try await send(request)
        do {
            return try Self.decoder.decode(Value.self, from: data)
        } catch {
            throw PerchError.notPerch
        }
    }

    private func request(_ path: String, query: [String: String?] = [:]) throws -> URLRequest {
        guard var parts = URLComponents(string: "\(address.absoluteString)/\(path)") else {
            throw PerchError.badAddress
        }
        let items = query.compactMap { name, value in value.map { URLQueryItem(name: name, value: $0) } }
        if !items.isEmpty { parts.queryItems = items }
        guard let url = parts.url else { throw PerchError.badAddress }
        var request = URLRequest(url: url)
        let credentials = Data("\(username):\(password)".utf8).base64EncodedString()
        request.setValue("Basic \(credentials)", forHTTPHeaderField: "Authorization")
        return request
    }

    private func send(_ request: URLRequest) async throws -> Data {
        let (data, response) = try await Self.urlSession.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        switch status {
        case 200..<300: return data
        case 401: throw PerchError.unauthorized
        default: throw PerchError.server(status)
        }
    }
}

private extension Date.ISO8601FormatStyle {
    /// The calendar day as the person sees it, not the day in UTC.
    var timeZoneFree: Self {
        var style = self
        style.timeZone = .current
        return style
    }
}
