import Foundation

/// Watchmode (https://api.watchmode.com): the list of services and what was added to them.
/// Free plan: 2,500 credits a month; each call here costs 1 credit.
enum Watchmode {
    static let service = "Watchmode"
    private static let base = "https://api.watchmode.com/v1/"
    /// Watchmode returns at most this many releases per call.
    static let releaseLimit = 250

    private static func get(_ path: String, _ query: [String: String]) async throws -> Data {
        guard let key = Net.key("WatchmodeKey") else { throw LookupError.noKey(service) }
        guard let url = Net.url(base + path, query) else { throw LookupError.unavailable(service) }
        return try await Net.get(url, service: service, headers: ["X-API-Key": key])
    }

    /// US subscription, free and TV-channel services.
    static func services() async throws -> [Service] {
        let data = try await get("sources/", ["regions": "US", "types": "sub,free,tve"])
        return try parseServices(data)
    }

    /// Titles added to any service between two dates (YYYY-MM-DD).
    static func releases(from start: String, to end: String) async throws -> [Release] {
        let data = try await get("releases/", ["start_date": start, "end_date": end, "limit": String(releaseLimit)])
        return try parseReleases(data)
    }

    /// Every US service that has a title, each with a link to the title on that service.
    /// `id` is a Watchmode id (1 credit) or "movie-278" / "tv-1396" for a TMDB id (2 credits).
    static func whereToWatch(_ id: String) async throws -> [WatchOption] {
        try parseSources(try await get("title/\(id)/sources/", ["regions": "US"]))
    }

    // MARK: - Parsing (separate so tests can feed sample JSON)

    static func parseSources(_ data: Data) throws -> [WatchOption] {
        struct Row: Decodable {
            let source_id: Int?
            let name: String
            let type: String?
            let web_url: String?
            let ios_url: String?
            let price: FlexNumber?
            let format: String?
        }
        let rows = try JSONDecoder().decode([Row].self, from: data)
        var seen = Set<String>()
        var options: [WatchOption] = []
        for row in rows {
            guard let link = (row.web_url ?? row.ios_url).flatMap(URL.init(string:)) else { continue }
            let kind = WatchOption.Kind(row.type)
            // One row per service and kind (Watchmode lists SD, HD and 4K separately); keep the lowest price.
            let key = "\(row.name)|\(kind.rawValue)"
            let price = row.price?.value
            if seen.contains(key) {
                if let price, let i = options.firstIndex(where: { "\($0.name)|\($0.kind.rawValue)" == key }),
                   options[i].price.map({ price < $0 }) ?? true {
                    options[i].price = price
                }
                continue
            }
            seen.insert(key)
            options.append(WatchOption(name: row.name, kind: kind, link: link, price: price, serviceId: row.source_id))
        }
        return options.sorted { ($0.kind.order, $0.name.lowercased()) < ($1.kind.order, $1.name.lowercased()) }
    }

    static func parseServices(_ data: Data) throws -> [Service] {
        struct Row: Decodable { let id: Int; let name: String; let type: String; let logo_100px: String? }
        return try JSONDecoder().decode([Row].self, from: data).map {
            Service(id: $0.id, name: $0.name, type: $0.type, logoURL: $0.logo_100px)
        }
    }

    static func parseReleases(_ data: Data) throws -> [Release] {
        struct Row: Decodable {
            let id: Int
            let title: String
            let type: String?
            let tmdb_id: Int?
            let tmdb_type: String?
            let imdb_id: String?
            let season_number: Int?
            let poster_url: String?
            let source_release_date: String
            let source_id: Int
            let source_name: String
            let is_original: Int?
        }
        struct Response: Decodable { let releases: [Row] }
        return try JSONDecoder().decode(Response.self, from: data).releases.map {
            Release(watchmodeId: $0.id,
                    title: $0.title,
                    mediaType: MediaType($0.tmdb_type, $0.type),
                    tmdbId: $0.tmdb_id == 0 ? nil : $0.tmdb_id,   // 0 means it doesn't know
                    imdbId: $0.imdb_id,
                    season: $0.season_number,
                    posterURL: $0.poster_url,
                    date: $0.source_release_date,
                    serviceId: $0.source_id,
                    serviceName: $0.source_name,
                    isOriginal: $0.is_original == 1)
        }
    }

    /// Splits "the last N days" into 3-day ranges, newest first, so each call stays under the limit.
    static func chunks(days: Int, today: Date, calendar: Calendar = .current) -> [(start: Date, end: Date)] {
        let end = calendar.startOfDay(for: today)
        guard days > 0, let first = calendar.date(byAdding: .day, value: -(days - 1), to: end) else { return [] }
        var result: [(start: Date, end: Date)] = []
        var chunkEnd = end
        while chunkEnd >= first {
            let back = calendar.date(byAdding: .day, value: -2, to: chunkEnd) ?? first
            let chunkStart = max(first, back)
            result.append((chunkStart, chunkEnd))
            guard let next = calendar.date(byAdding: .day, value: -1, to: chunkStart) else { break }
            chunkEnd = next
        }
        return result
    }
}
