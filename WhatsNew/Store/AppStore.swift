import Foundation

/// App state, caching and saved settings.
/// Caching keeps both free plans comfortable: the New list costs about 5 Watchmode credits and
/// refreshes when opened, at most every 12 hours unless pulled (nothing runs in the background); each title's scores are fetched from MDBList
/// at most once a day.
@MainActor
final class AppStore: ObservableObject {
    enum MediaFilter: String, CaseIterable, Identifiable {
        case all = "All", movies = "Movies", shows = "Series"
        var id: Self { self }
    }

    @Published private(set) var allServices: [Service] = []
    @Published var selectedServiceIds: Set<Int> = [] {
        didSet { save(Array(selectedServiceIds), Keys.selected) }
    }
    @Published private(set) var releases: [Release] = []
    @Published private(set) var lastFetch: Date?
    @Published private(set) var possiblyTruncated = false
    @Published var days = 14 {
        didSet { UserDefaults.standard.set(days, forKey: Keys.days) }
    }
    @Published var filter: MediaFilter = .all
    @Published private(set) var ratings: [String: Ratings] = [:]
    /// Where-to-watch links by "movie-278" / "tv-1396", with when they were fetched.
    @Published private(set) var watchOptions: [String: CachedOptions] = [:]
    @Published private(set) var isLoading = false
    @Published var problem: String?

    private var inFlight: Set<String> = []
    private var fetchedDays: Int?

    private enum Keys {
        static let services = "services.v1", servicesDate = "servicesDate.v1", selected = "selected.v1"
        static let releases = "releases.v1", lastFetch = "lastFetch.v1", fetchedDays = "fetchedDays.v1"
        static let days = "days.v1", ratings = "ratings.v1", watch = "watch.v1"
    }

    init() {
        let d = UserDefaults.standard
        allServices = load([Service].self, Keys.services) ?? []
        selectedServiceIds = Set(load([Int].self, Keys.selected) ?? [])
        releases = load([Release].self, Keys.releases) ?? []
        lastFetch = d.object(forKey: Keys.lastFetch) as? Date
        fetchedDays = d.object(forKey: Keys.fetchedDays) as? Int
        // Lists saved before 1.1.0 could hold TMDB id 0, which never opens: fetch a new list.
        if releases.contains(where: { $0.tmdbId == 0 }) { lastFetch = nil }
        let savedDays = d.integer(forKey: Keys.days)
        days = savedDays > 0 ? savedDays : 14
        let weekAgo = Date().addingTimeInterval(-7 * 24 * 3600)
        ratings = (load([String: Ratings].self, Keys.ratings) ?? [:]).filter { $0.value.fetched > weekAgo }
        watchOptions = (load([String: CachedOptions].self, Keys.watch) ?? [:]).filter { $0.value.fetched > weekAgo }
    }

    struct CachedOptions: Codable {
        let fetched: Date
        let options: [WatchOption]
    }

    // MARK: - What the screens show

    var visibleReleases: [Release] {
        releases.filter { r in
            guard selectedServiceIds.contains(r.serviceId) else { return false }
            switch filter {
            case .all: return true
            case .movies: return r.mediaType == .movie
            case .shows: return r.mediaType == .show
            }
        }
    }

    /// Newest day first; titles A–Z within a day.
    var releasesByDate: [(date: String, items: [Release])] {
        let groups = Dictionary(grouping: visibleReleases, by: \.date)
        return groups.keys.sorted(by: >).map { day in
            (day, groups[day]!.sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending })
        }
    }

    var selectedServices: [Service] {
        allServices.filter { selectedServiceIds.contains($0.id) }
    }

    func logoURL(serviceId: Int?) -> URL? {
        allServices.first { $0.id == serviceId }?.logoURL.flatMap(URL.init(string:))
    }

    /// Whether a title streams on a chosen service. With none chosen (or the list not loaded), everything counts.
    func isOnMyServices(_ title: FoundTitle) -> Bool {
        let mine = selectedServices
        return mine.isEmpty || title.streams(onAnyOf: mine)
    }

    // MARK: - Services and new releases (Watchmode)

    func loadServicesIfNeeded() async {
        let fetched = UserDefaults.standard.object(forKey: Keys.servicesDate) as? Date
        let stale = fetched.map { Date().timeIntervalSince($0) > 7 * 24 * 3600 } ?? true
        // Also true for an empty list, and for one saved before logos were kept.
        let noLogos = allServices.allSatisfy { $0.logoURL == nil }
        guard noLogos || stale else { return }
        do {
            allServices = try await Watchmode.services()
                .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
            save(allServices, Keys.services)
            UserDefaults.standard.set(Date(), forKey: Keys.servicesDate)
            if selectedServiceIds.isEmpty {
                // First run: every app we know (TV Remote's five and the four we use sometimes).
                selectedServiceIds = Set(allServices.filter { StreamingApp.forWatchmodeService($0.name) != nil }.map(\.id))
            }
        } catch is CancellationError {
        } catch {
            problem = error.localizedDescription
        }
    }

    func refreshReleases(force: Bool = false) async {
        if !force, let last = lastFetch, fetchedDays == days, Date().timeIntervalSince(last) < 12 * 3600 { return }
        guard !isLoading else { return }
        isLoading = true
        problem = nil
        defer { isLoading = false }
        do {
            var all: [Release] = []
            var truncated = false
            for chunk in Watchmode.chunks(days: days, today: Date()) {
                let items = try await Watchmode.releases(from: Self.ymd(chunk.start), to: Self.ymd(chunk.end))
                all += items
                truncated = truncated || items.count >= Watchmode.releaseLimit
            }
            var seen = Set<String>()
            releases = await Self.fillingInTMDBIds(all.filter { seen.insert($0.id).inserted })
            possiblyTruncated = truncated
            lastFetch = Date()
            fetchedDays = days
            save(releases, Keys.releases)
            UserDefaults.standard.set(lastFetch, forKey: Keys.lastFetch)
            UserDefaults.standard.set(days, forKey: Keys.fetchedDays)
        } catch is CancellationError {
        } catch {
            problem = error.localizedDescription
        }
    }

    /// Watchmode doesn't know the TMDB id of some brand-new titles, but usually sends the IMDb id. TMDB is free to ask.
    private static func fillingInTMDBIds(_ releases: [Release]) async -> [Release] {
        var releases = releases
        for i in releases.indices where releases[i].tmdbId == nil {
            guard let imdb = releases[i].imdbId, !imdb.isEmpty,
                  let hit = try? await TitleFinder.lookUp(imdbId: imdb) else { continue }
            releases[i].tmdbId = hit.tmdbId
            releases[i].mediaType = hit.type
            releases[i].posterURL = releases[i].posterURL ?? hit.posterURL
        }
        return releases
    }

    // MARK: - Scores (MDBList), cached for a day

    func cachedRatings(_ type: MediaType, _ id: Int) -> Ratings? {
        guard let r = ratings[ratingsKey(type, id)], Date().timeIntervalSince(r.fetched) < 24 * 3600 else { return nil }
        return r
    }

    /// Scores less than a day old, to hand to a search.
    var freshRatings: [String: Ratings] {
        ratings.filter { Date().timeIntervalSince($0.value.fetched) < 24 * 3600 }
    }

    func remember(_ r: Ratings, type: MediaType, id: Int) {
        ratings[ratingsKey(type, id)] = r
        save(ratings, Keys.ratings)
    }

    func loadRatings(_ type: MediaType, _ id: Int?) async {
        guard let id, TitleFinder.hasScores, cachedRatings(type, id) == nil else { return }
        let key = ratingsKey(type, id)
        guard !inFlight.contains(key) else { return }
        inFlight.insert(key)
        defer { inFlight.remove(key) }
        if let r = try? await MDBList.ratings(type, tmdbId: id) {
            remember(r, type: type, id: id)
        }
    }

    // MARK: - Where to watch (Watchmode), cached for a day

    static func titleKey(_ type: MediaType, _ tmdbId: Int) -> String { "\(type.tmdbPath)-\(tmdbId)" }

    func options(for title: FoundTitle) -> [WatchOption]? {
        guard let cached = watchOptions[Self.titleKey(title.mediaType, title.tmdbId)],
              Date().timeIntervalSince(cached.fetched) < 24 * 3600 else { return nil }
        return cached.options
    }

    /// 1 credit with a Watchmode id (titles from the New list), 2 with only a TMDB id (search).
    func loadWatchOptions(for title: FoundTitle) async {
        guard Net.key("WatchmodeKey") != nil, options(for: title) == nil else { return }
        let key = Self.titleKey(title.mediaType, title.tmdbId)
        let flight = "watch:" + key
        guard !inFlight.contains(flight) else { return }
        inFlight.insert(flight)
        defer { inFlight.remove(flight) }
        let id = title.watchmodeId.map(String.init) ?? key
        guard let found = try? await Watchmode.whereToWatch(id) else { return }
        watchOptions[key] = CachedOptions(fetched: Date(), options: found)
        save(watchOptions, Keys.watch)
    }

    func clearCaches() {
        releases = []
        ratings = [:]
        watchOptions = [:]
        lastFetch = nil
        allServices = []
        for key in [Keys.releases, Keys.lastFetch, Keys.ratings, Keys.watch, Keys.services, Keys.servicesDate] {
            UserDefaults.standard.removeObject(forKey: key)
        }
    }

    // MARK: - Helpers

    static func ymd(_ date: Date) -> String {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: date)
    }

    private func save<T: Encodable>(_ value: T, _ key: String) {
        if let data = try? JSONEncoder().encode(value) { UserDefaults.standard.set(data, forKey: key) }
    }

    private func load<T: Decodable>(_ type: T.Type, _ key: String) -> T? {
        UserDefaults.standard.data(forKey: key).flatMap { try? JSONDecoder().decode(type, from: $0) }
    }
}
