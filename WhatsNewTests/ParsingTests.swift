import Foundation
import Testing
@testable import WhatsNew

/// Sample replies are shaped like the services' documented examples. Nothing here reaches the internet.
struct MDBListTests {
    @Test func readsEveryScoreGoogleShows() throws {
        let json = """
        {"ids": {"imdb": "tt0903747", "tmdb": 1396},
         "ratings": [
           {"source": "imdb", "value": 7.3, "votes": 412000},
           {"source": "tomatoes", "value": 72, "votes": 207, "url": "/m/some_title"},
           {"source": "popcorn", "value": "72", "votes": 2500},
           {"source": "metacritic", "value": 72, "votes": 40},
           {"source": "metacriticuser", "value": 58, "votes": 300},
           {"source": "letterboxd", "value": 3.6, "votes": 90000},
           {"source": "trakt", "value": null},
           {"source": "somethingnew", "value": {"odd": true}}
         ]}
        """
        let r = try MDBList.parse(Data(json.utf8))
        #expect(r.imdb == 7.3)
        #expect(r.tomatometer == 72)
        #expect(r.criticsCount == 207)
        #expect(r.popcornmeter == 72)       // sent as a string
        #expect(r.metascore == 72)
        #expect(r.metacriticUser == 5.8)    // 58 becomes 5.8 out of 10
        #expect(r.letterboxd == 3.6)
        #expect(r.rottenTomatoesPage == URL(string: "https://www.rottentomatoes.com/m/some_title"))
        #expect(r.imdbPage == URL(string: "https://www.imdb.com/title/tt0903747/"))
        #expect(r.summary == "RT 72% (Popcorn 72%) · IMDb 7.3 · Metascore 72 (user 5.8) · Letterboxd 3.6")
    }

    @Test func newTitlesOftenHaveNoScores() throws {
        let r = try MDBList.parse(Data(#"{"ratings": [{"source": "imdb", "value": null}]}"#.utf8))
        #expect(!r.hasAny)
        #expect(r.summary == "Not rated yet")
    }
}

struct WatchmodeTests {
    @Test func readsReleases() throws {
        let json = """
        {"releases": [
          {"id": 3165490, "title": "Slow Horses", "type": "tv_series", "tmdb_id": 95480, "tmdb_type": "tv",
           "imdb_id": "tt5875444", "season_number": 1, "poster_url": "http://example.com/p.jpg",
           "source_release_date": "2022-04-01", "source_id": 371, "source_name": "AppleTV+", "is_original": 1},
          {"id": 1, "title": "A Movie", "type": "movie", "tmdb_id": null, "tmdb_type": null,
           "source_release_date": "2022-04-02", "source_id": 203, "source_name": "Netflix", "is_original": 0}
        ]}
        """
        let releases = try Watchmode.parseReleases(Data(json.utf8))
        #expect(releases.count == 2)
        #expect(releases[0].mediaType == .show)
        #expect(releases[0].season == 1)
        #expect(releases[0].isOriginal)
        #expect(releases[1].mediaType == .movie)
        #expect(releases[1].tmdbId == nil)
    }

    @Test func whereToWatchHasOneRowPerServiceWithTheLowestPrice() throws {
        let json = """
        [
          {"source_id": 387, "name": "Peacock", "type": "sub", "region": "US", "web_url": "https://www.peacocktv.com/watch/x"},
          {"source_id": 24, "name": "Apple TV", "type": "buy", "region": "US", "web_url": "https://tv.apple.com/b", "price": 19.99, "format": "4K"},
          {"source_id": 24, "name": "Apple TV", "type": "buy", "region": "US", "web_url": "https://tv.apple.com/b", "price": 14.99, "format": "HD"},
          {"source_id": 24, "name": "Apple TV", "type": "rent", "region": "US", "web_url": "https://tv.apple.com/r", "price": 3.99},
          {"source_id": 1, "name": "AMC+", "type": "sub", "region": "US", "web_url": "https://www.amcplus.com/x"},
          {"source_id": 2, "name": "No Link", "type": "sub", "region": "US"}
        ]
        """
        let options = try Watchmode.parseSources(Data(json.utf8))
        #expect(options.map(\.name) == ["AMC+", "Peacock", "Apple TV", "Apple TV"])
        #expect(options.map(\.kind) == [.subscription, .subscription, .rent, .buy])
        #expect(options.last?.price == 14.99)
        #expect(options[1].link == URL(string: "https://www.peacocktv.com/watch/x"))
    }

    @Test func fourteenDaysIsFiveCallsWithNoGaps() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/New_York")!
        let today = calendar.date(from: DateComponents(year: 2026, month: 12, day: 9, hour: 19))!
        let chunks = Watchmode.chunks(days: 14, today: today, calendar: calendar)
        #expect(chunks.count == 5)
        #expect(chunks.first?.end == calendar.startOfDay(for: today))
        #expect(chunks.last?.start == calendar.date(byAdding: .day, value: -13, to: calendar.startOfDay(for: today)))
        for (newer, older) in zip(chunks, chunks.dropFirst()) {
            #expect(calendar.date(byAdding: .day, value: 1, to: older.end) == newer.start)
        }
    }
}

struct AppTests {
    @Test(arguments: [("Netflix", "Netflix"), ("AppleTV+", "Apple TV"), ("Apple TV+", "Apple TV"),
                      ("Prime Video", "Prime"), ("Hulu", "Hulu"), ("YouTube", "YouTube")])
    func ourFiveApps(_ watchmodeName: String, _ app: String) {
        #expect(StreamingApp.forWatchmodeService(watchmodeName)?.name == app)
    }

    // Names as Watchmode's US source list gave them, December 2026.
    @Test(arguments: [("Disney+", "Disney+"), ("HBO Max", "HBO Max"), ("Max", "HBO Max"),
                      ("Paramount+", "Paramount+"), ("Paramount+ with Showtime", "Paramount+"),
                      ("Peacock", "Peacock"), ("Peacock Premium", "Peacock")])
    func occasionalApps(_ watchmodeName: String, _ app: String) {
        #expect(StreamingApp.forWatchmodeService(watchmodeName)?.name == app)
    }

    @Test func otherServicesAreNotOurs() {
        #expect(StreamingApp.forWatchmodeService("YouTube TV") == nil)
        #expect(StreamingApp.forWatchmodeService("Cinemax") == nil)
        // The same services sold through another app's channels
        #expect(StreamingApp.forWatchmodeService("Hulu on Disney+") == nil)
        #expect(StreamingApp.forWatchmodeService("HBO Max (Via Amazon Prime)") == nil)
        #expect(StreamingApp.forWatchmodeService("Paramount+ Roku Channel") == nil)
        #expect(StreamingApp.forWatchmodeService("Peacock Premium Plus Amazon Channel") == nil)
    }

    @Test func searchWordsAreFullyEncoded() {
        let url = Net.url("https://api.themoviedb.org/3/search/multi", ["query": "Fast & Furious", "api_key": "k"])
        #expect(url?.absoluteString == "https://api.themoviedb.org/3/search/multi?api_key=k&query=Fast%20%26%20Furious")
    }

    @Test func counts() {
        #expect(RatingText.count(207, "Review") == "207 Reviews")
        #expect(RatingText.count(250_000, "Rating", plus: true) == "250K+ Ratings")
        #expect(RatingText.count(nil, "Review") == nil)
    }
}
