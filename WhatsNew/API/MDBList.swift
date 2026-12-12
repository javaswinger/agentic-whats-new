import Foundation

/// MDBList (https://mdblist.com): one call returns Rotten Tomatoes (Tomatometer and Popcornmeter),
/// IMDb, Metacritic (Metascore and user score), Letterboxd and more, by TMDB id.
/// Same key and endpoint as TV Remote's Find it.
enum MDBList {
    static let service = "MDBList"

    static func ratings(_ type: MediaType, tmdbId: Int) async throws -> Ratings {
        guard let key = Net.key("MDBListKey") else { throw LookupError.noKey(service) }
        guard let url = Net.url("https://api.mdblist.com/tmdb/\(type.rawValue)/\(tmdbId)", ["apikey": key]) else {
            throw LookupError.unavailable(service)
        }
        return try parse(try await Net.get(url, service: service))
    }

    static func parse(_ data: Data) throws -> Ratings {
        struct Rating: Decodable {
            let source: String
            let value: Double?
            let votes: Int?
            let url: String?

            enum CodingKeys: CodingKey { case source, value, votes, url }
            init(from decoder: Decoder) throws {
                let c = try decoder.container(keyedBy: CodingKeys.self)
                source = try c.decode(String.self, forKey: .source)
                // Entries vary in type from site to site; a bad field only drops that field.
                // try? flattens the optional, so these are FlexNumber? (Swift 5).
                value = (try? c.decodeIfPresent(FlexNumber.self, forKey: .value))?.value
                votes = ((try? c.decodeIfPresent(FlexNumber.self, forKey: .votes))?.value).map { Int($0) }
                url = try? c.decodeIfPresent(String.self, forKey: .url)
            }
        }
        struct IDs: Decodable { let imdb: String? }
        struct Response: Decodable {
            let ratings: [Rating]?
            let ids: IDs?
            enum CodingKeys: CodingKey { case ratings, ids }
            init(from decoder: Decoder) throws {
                let c = try decoder.container(keyedBy: CodingKeys.self)
                ratings = try c.decodeIfPresent([Rating].self, forKey: .ratings)
                ids = try? c.decodeIfPresent(IDs.self, forKey: .ids)
            }
        }

        let response = try JSONDecoder().decode(Response.self, from: data)
        var out = Ratings()
        out.imdbId = response.ids?.imdb
        for r in response.ratings ?? [] {
            // No value, or a zero nobody voted for, means no rating there.
            guard let value = r.value, value > 0 || (r.votes ?? 0) > 0 else { continue }
            switch r.source.lowercased() {
            case "tomatoes":
                out.tomatometer = value
                out.criticsCount = r.votes
                out.rottenTomatoesPath = r.url
            case "popcorn", "tomatoesaudience":
                out.popcornmeter = value
                out.audienceCount = r.votes
            case "imdb":
                out.imdb = value
                out.imdbCount = r.votes
            case "metacritic":
                out.metascore = value
                out.metascoreCount = r.votes
            case "metacriticuser":
                out.metacriticUser = value > 10 ? value / 10 : value   // keep it out of 10
                out.metacriticUserCount = r.votes
            case "letterboxd":
                out.letterboxd = value
                out.letterboxdCount = r.votes
            default:
                break
            }
        }
        out.fetched = Date()
        return out
    }
}
