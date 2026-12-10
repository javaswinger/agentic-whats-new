import Foundation

enum MediaType: String, Codable, Hashable {
    case movie
    case show

    /// Watchmode sends `tmdb_type` "movie"/"tv" and `type` "movie"/"tv_series"/…; TMDB sends `media_type` "movie"/"tv".
    init(_ values: String?...) {
        self = values.contains("movie") ? .movie : .show
    }

    var label: String { self == .movie ? "Movie" : "Series" }
    /// TMDB's path segment.
    var tmdbPath: String { self == .movie ? "movie" : "tv" }
}

/// Key for cached scores: "movie:278", "show:1396".
func ratingsKey(_ type: MediaType, _ tmdbId: Int) -> String { "\(type.rawValue):\(tmdbId)" }

/// A streaming service from Watchmode's /sources.
struct Service: Codable, Identifiable, Hashable {
    let id: Int
    let name: String
    let type: String          // sub, free, tve, purchase
}

/// One place to watch a title, with a link straight to it on that service (from Watchmode).
struct WatchOption: Codable, Hashable, Identifiable {
    enum Kind: String, Codable {
        case subscription, free, tvApp, rent, buy

        init(_ watchmodeType: String?) {
            switch watchmodeType {
            case "free": self = .free
            case "tve": self = .tvApp
            case "rent": self = .rent
            case "buy", "purchase": self = .buy
            default: self = .subscription
            }
        }

        var label: String {
            switch self {
            case .subscription: return "Subscription"
            case .free: return "Free"
            case .tvApp: return "With a TV provider"
            case .rent: return "Rent"
            case .buy: return "Buy"
            }
        }

        var order: Int {
            switch self {
            case .subscription: return 0
            case .free: return 1
            case .tvApp: return 2
            case .rent: return 3
            case .buy: return 4
            }
        }
    }

    let name: String
    let kind: Kind
    /// Opens the title on that service (its app, if installed and it supports links).
    let link: URL
    var price: Double?

    var id: String { "\(name)|\(kind.rawValue)" }

    var detail: String {
        guard let price, kind == .rent || kind == .buy else { return kind.label }
        return "\(kind.label) " + price.formatted(.currency(code: "USD"))
    }
}

/// A title newly added to a service, from Watchmode's /releases.
struct Release: Codable, Identifiable, Hashable {
    let watchmodeId: Int
    let title: String
    let mediaType: MediaType
    let tmdbId: Int?
    let season: Int?
    let posterURL: String?
    let date: String           // YYYY-MM-DD
    let serviceId: Int
    let serviceName: String
    let isOriginal: Bool

    var id: String { "\(watchmodeId)-\(serviceId)-\(season ?? 0)" }
}

/// Ratings for one title, from MDBList. Counts are reviews (critics) or ratings (audiences).
struct Ratings: Codable, Hashable {
    var tomatometer: Double?        // Rotten Tomatoes critics, %
    var criticsCount: Int?
    var popcornmeter: Double?       // Rotten Tomatoes audience, %
    var audienceCount: Int?
    var imdb: Double?               // /10
    var imdbCount: Int?
    var metascore: Double?          // /100
    var metacriticUser: Double?     // /10
    var letterboxd: Double?         // /5
    var letterboxdCount: Int?
    var rottenTomatoesPath: String?
    var imdbId: String?
    var fetched = Date()

    var hasAny: Bool {
        [tomatometer, popcornmeter, imdb, metascore, metacriticUser, letterboxd].contains { $0 != nil }
    }

    /// One line for lists, in the order Google shows them:
    /// "RT 72% (Popcorn 72%) · IMDb 7.3 · Metascore 72 (user 5.8) · Letterboxd 3.6"
    var summary: String {
        var parts: [String] = []
        switch (tomatometer, popcornmeter) {
        case let (t?, p?): parts.append("RT \(Int(t))% (Popcorn \(Int(p))%)")
        case let (t?, nil): parts.append("RT \(Int(t))%")
        case let (nil, p?): parts.append("Popcorn \(Int(p))%")
        default: break
        }
        if let imdb { parts.append("IMDb " + Self.one(imdb)) }
        switch (metascore, metacriticUser) {
        case let (m?, u?): parts.append("Metascore \(Int(m)) (user \(Self.one(u)))")
        case let (m?, nil): parts.append("Metascore \(Int(m))")
        case let (nil, u?): parts.append("Metacritic user \(Self.one(u))")
        default: break
        }
        if let letterboxd { parts.append("Letterboxd " + Self.one(letterboxd)) }
        return parts.isEmpty ? "Not rated yet" : parts.joined(separator: " · ")
    }

    static func one(_ value: Double) -> String { String(format: "%.1f", value) }

    var rottenTomatoesPage: URL? {
        rottenTomatoesPath.flatMap { $0.hasPrefix("/") ? URL(string: "https://www.rottentomatoes.com" + $0) : nil }
    }

    var imdbPage: URL? {
        imdbId.flatMap { $0.isEmpty ? nil : URL(string: "https://www.imdb.com/title/\($0)/") }
    }
}

enum LookupError: LocalizedError {
    case noKey(String)
    case badKey(String)
    case offline
    case unavailable(String)
    case rateLimited(String)

    var errorDescription: String? {
        switch self {
        case .noKey(let s): return "No \(s) key. Add it to Config/Local.xcconfig (see the README)."
        case .badKey(let s): return "\(s) didn't accept the key."
        case .offline: return "Can't reach the internet. Check the iPhone's connection."
        case .unavailable(let s): return "\(s) isn't working right now. Try again in a minute."
        case .rateLimited(let s): return "\(s) says too many requests. Try again later."
        }
    }
}

/// Shared networking: keys from Info.plist (filled from Config/Local.xcconfig), short timeouts,
/// and plain-language errors.
enum Net {
    static let session: URLSession = {
        let c = URLSessionConfiguration.ephemeral
        c.timeoutIntervalForRequest = 15
        return URLSession(configuration: c)
    }()

    /// Same rule as TV Remote: trims spaces and stray quotes; empty means missing.
    static func key(_ name: String) -> String? {
        let value = (Bundle.main.object(forInfoDictionaryKey: name) as? String)?
            .trimmingCharacters(in: CharacterSet(charactersIn: " \""))
        return value?.isEmpty == false ? value : nil
    }

    static func get(_ url: URL, service: String, headers: [String: String] = [:]) async throws -> Data {
        var request = URLRequest(url: url)
        for (k, v) in headers { request.setValue(v, forHTTPHeaderField: k) }
        let data: Data, response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            if error is CancellationError || (error as? URLError)?.code == .cancelled { throw CancellationError() }
            throw LookupError.offline
        }
        switch (response as? HTTPURLResponse)?.statusCode ?? 0 {
        case 200..<300: return data
        case 401, 403: throw LookupError.badKey(service)
        case 429: throw LookupError.rateLimited(service)
        default: throw LookupError.unavailable(service)
        }
    }

    /// Percent-encodes everything but letters, digits and -._~ (from TV Remote's BoxApp).
    static func encoded(_ words: String) -> String {
        var allowed = CharacterSet.alphanumerics.intersection(CharacterSet(charactersIn: "\u{0}"..."\u{7F}"))
        allowed.insert(charactersIn: "-._~")
        return words.addingPercentEncoding(withAllowedCharacters: allowed) ?? ""
    }

    /// Builds the address by hand so "&", "+" and "=" in search words are encoded too (as TV Remote does).
    static func url(_ base: String, _ query: [String: String]) -> URL? {
        let pairs = query.map { "\($0.key)=\(encoded($0.value))" }.sorted()
        return URL(string: pairs.isEmpty ? base : base + "?" + pairs.joined(separator: "&"))
    }
}

/// Decodes a number sent as a number, a string or null.
struct FlexNumber: Decodable {
    let value: Double?

    init(from decoder: Decoder) throws {
        let c = try decoder.singleValueContainer()
        if c.decodeNil() {
            value = nil
        } else if let d = try? c.decode(Double.self) {
            value = d
        } else if let s = try? c.decode(String.self) {
            value = Double(s.trimmingCharacters(in: CharacterSet(charactersIn: "% ")).replacingOccurrences(of: ",", with: ""))
        } else {
            value = nil
        }
    }
}
