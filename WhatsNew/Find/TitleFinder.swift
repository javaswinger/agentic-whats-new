import Foundation

/// A movie or show, with ratings and where it can be watched in the US.
/// Extracted from TV Remote's Find it; ratings now include Metacritic and Letterboxd.
struct FoundTitle: Identifiable, Hashable {
    let id: String
    let tmdbId: Int
    let mediaType: MediaType
    let name: String
    /// Set when it differs from the English name.
    let originalName: String?
    /// For example "2026 · TV series · Dutch".
    let summary: String
    let overview: String
    let posterURL: URL?
    /// Our apps that stream it.
    let apps: [StreamingApp]
    /// Other services that stream it.
    let otherServices: [String]
    let rentOrBuy: [String]
    var ratings: Ratings?
    /// Known when the title came from the New list; makes the where-to-watch lookup cheaper.
    var watchmodeId: Int?

    /// Whether any of these services streams it, going by TMDB's list (so no Watchmode credits).
    func streams(onAnyOf services: [Service]) -> Bool {
        let selectedApps = Set(services.compactMap { StreamingApp.forWatchmodeService($0.name) })
        if !selectedApps.isDisjoint(with: apps) { return true }
        let names = Set(services.map { StreamingApp.comparable($0.name) })
        return otherServices.contains { names.contains(StreamingApp.comparable($0)) }
    }
}

/// Looks up titles on TMDB (services come from JustWatch), and scores from MDBList.
enum TitleFinder {
    private static let region = "US"
    private static let maxResults = 8

    static var hasScores: Bool { Net.key("MDBListKey") != nil }

    /// `cached`: scores already known (by `ratingsKey`), so those titles skip MDBList.
    static func search(_ words: String, cached: [String: Ratings] = [:]) async throws -> [FoundTitle] {
        guard let key = Net.key("TMDBKey") else { throw LookupError.noKey("TMDB") }
        let found: SearchResponse = try await tmdb("/search/multi", key, ["query": words])
        let hits = found.results.filter { $0.mediaType == "movie" || $0.mediaType == "tv" }.prefix(maxResults)
        return try await withThrowingTaskGroup(of: (Int, FoundTitle?).self) { group in
            for (i, hit) in hits.enumerated() {
                let type = MediaType(hit.mediaType)
                let known = cached[ratingsKey(type, hit.id)]
                group.addTask { (i, try await title(type, id: hit.id, key: key, cached: known)) }
            }
            var titles: [(Int, FoundTitle)] = []
            for try await (i, title) in group {
                if let title { titles.append((i, title)) }
            }
            return titles.sorted { $0.0 < $1.0 }.map(\.1)   // TMDB's order: best match first
        }
    }

    /// One title by TMDB id (used when opening a new release).
    static func title(_ type: MediaType, id: Int, cached: Ratings? = nil) async throws -> FoundTitle? {
        guard let key = Net.key("TMDBKey") else { throw LookupError.noKey("TMDB") }
        return try await title(type, id: id, key: key, cached: cached)
    }

    /// Finds a title on TMDB by its IMDb id. Nil if TMDB doesn't have it.
    static func lookUp(imdbId: String) async throws -> IMDbMatch.Hit? {
        guard let key = Net.key("TMDBKey") else { throw LookupError.noKey("TMDB") }
        let match: IMDbMatch = try await tmdb("/find/\(Net.encoded(imdbId))", key, ["external_source": "imdb_id"])
        return match.hit
    }

    private static func title(_ type: MediaType, id: Int, key: String, cached: Ratings?) async throws -> FoundTitle? {
        let isTV = type == .show
        let d: Details = try await tmdb("/\(type.tmdbPath)/\(id)", key, ["append_to_response": "watch/providers"])
        guard let name = d.title ?? d.name else { return nil }
        let original = d.originalTitle ?? d.originalName
        let year = (d.releaseDate ?? d.firstAirDate ?? "").prefix(4)
        let language = d.originalLanguage == "en" ? nil
            : Locale(identifier: "en_US").localizedString(forLanguageCode: d.originalLanguage ?? "")
        let summary = [year.isEmpty ? nil : String(year), isTV ? "TV series" : "Movie", language]
            .compactMap { $0 }.joined(separator: " · ")

        let offers = d.providers?.results[region]
        let streaming = (offers?.flatrate ?? []) + (offers?.free ?? []) + (offers?.ads ?? [])
        let ids = Set(streaming.map(\.id))
        let ours = Set(StreamingApp.all.flatMap(\.tmdbProviders))

        var ratings = cached
        if ratings == nil, hasScores {
            ratings = try? await MDBList.ratings(type, tmdbId: id)   // scores are a bonus
        }
        return FoundTitle(
            id: "\(type.tmdbPath)-\(id)",
            tmdbId: id,
            mediaType: type,
            name: name,
            originalName: original == name ? nil : original,
            summary: summary,
            overview: d.overview ?? "",
            posterURL: d.posterPath.flatMap { URL(string: "https://image.tmdb.org/t/p/w185\($0)") },
            apps: StreamingApp.all.filter { !ids.isDisjoint(with: $0.tmdbProviders) },
            otherServices: unique(streaming.filter { !ours.contains($0.id) }.map(\.name)),
            rentOrBuy: unique(((offers?.rent ?? []) + (offers?.buy ?? [])).map(\.name)),
            ratings: ratings)
    }

    private static func tmdb<T: Decodable>(_ path: String, _ key: String, _ query: [String: String]) async throws -> T {
        var query = query
        query["api_key"] = key
        guard let url = Net.url("https://api.themoviedb.org/3" + path, query) else {
            throw LookupError.unavailable("TMDB")
        }
        let data = try await Net.get(url, service: "TMDB")
        do { return try JSONDecoder().decode(T.self, from: data) } catch { throw LookupError.unavailable("TMDB") }
    }

    private static func unique(_ names: [String]) -> [String] {
        var seen = Set<String>()
        return names.filter { seen.insert($0).inserted }
    }
}

// MARK: - Responses

struct SearchResponse: Decodable {
    struct Hit: Decodable {
        let id: Int
        let mediaType: String
        enum CodingKeys: String, CodingKey { case id, mediaType = "media_type" }
    }
    let results: [Hit]

    init(from decoder: Decoder) throws {
        // People and other result types have no media_type we use; skip them instead of failing.
        struct Loose: Decodable { let id: Int?; let media_type: String? }
        let c = try decoder.container(keyedBy: CodingKeys.self)
        results = try c.decode([Loose].self, forKey: .results).compactMap { row in
            guard let id = row.id, let type = row.media_type else { return nil }
            return Hit(id: id, mediaType: type)
        }
    }
    init(results: [Hit]) { self.results = results }
    enum CodingKeys: CodingKey { case results }
}

/// TMDB's /find reply: the same title as a movie or a series.
struct IMDbMatch: Decodable {
    struct Row: Decodable { let id: Int; let poster_path: String? }
    struct Hit: Equatable { let type: MediaType; let tmdbId: Int; let posterURL: String? }
    let movie_results, tv_results: [Row]?

    var hit: Hit? {
        func make(_ type: MediaType, _ row: Row?) -> Hit? {
            row.map { Hit(type: type, tmdbId: $0.id,
                          posterURL: $0.poster_path.map { "https://image.tmdb.org/t/p/w185" + $0 }) }
        }
        return make(.show, tv_results?.first) ?? make(.movie, movie_results?.first)
    }
}

struct Details: Decodable {
    struct Providers: Decodable { let results: [String: Offers] }
    struct Offers: Decodable { let flatrate, free, ads, rent, buy: [Provider]? }
    struct Provider: Decodable {
        let id: Int
        let name: String
        enum CodingKeys: String, CodingKey { case id = "provider_id", name = "provider_name" }
    }
    let title, name, originalTitle, originalName, originalLanguage: String?
    let releaseDate, firstAirDate, overview, posterPath: String?
    let providers: Providers?

    enum CodingKeys: String, CodingKey {
        case title, name, overview
        case originalTitle = "original_title", originalName = "original_name"
        case originalLanguage = "original_language", posterPath = "poster_path"
        case releaseDate = "release_date", firstAirDate = "first_air_date"
        case providers = "watch/providers"
    }
}
