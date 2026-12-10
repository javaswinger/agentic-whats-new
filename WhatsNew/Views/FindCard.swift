import SwiftUI

/// One title: poster, summary, the ratings Google shows, and where it streams.
/// Extracted from TV Remote's Find it card.
struct FindCard: View {
    @EnvironmentObject private var store: AppStore
    let title: FoundTitle

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                AsyncImage(url: title.posterURL) { $0.resizable().scaledToFill() } placeholder: { Color("ButtonFill") }
                    .frame(width: 72, height: 108)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text(title.name).font(.headline)
                    if let original = title.originalName {
                        Text(original).font(.footnote).foregroundStyle(.secondary)
                    }
                    Text(title.summary).font(.footnote).foregroundStyle(.secondary)
                    if !title.overview.isEmpty {
                        Text(title.overview).font(.footnote).lineLimit(4)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            RatingsGrid(name: title.name, ratings: title.ratings)
            watch
        }
        .padding()
        .background(Color("CardBackground"), in: RoundedRectangle(cornerRadius: 16))
    }

    /// Links to the title on every service that has it (Watchmode). Until they load, or without a
    /// Watchmode key, the service names from TMDB show instead.
    @ViewBuilder
    private var watch: some View {
        let options = store.options(for: title)
        VStack(alignment: .leading, spacing: 8) {
            Text("Where to watch").font(.subheadline.weight(.semibold))
            if let options, !options.isEmpty {
                ForEach(options) { option in
                    Link(destination: option.link) { WatchRow(option: option) }
                        .buttonStyle(SoftButtonStyle(shape: RoundedRectangle(cornerRadius: 10)))
                        .accessibilityLabel("\(option.name), \(option.detail)")
                        .accessibilityHint("Opens it on \(option.name)")
                }
            } else {
                HStack(spacing: 10) {
                    ForEach(title.apps) { app in
                        AppIcon(app: app).frame(width: 40, height: 40).accessibilityLabel("On \(app.name)")
                    }
                    if options == nil && Net.key("WatchmodeKey") != nil { ProgressView() }
                }
                Text(fallbackText).font(.footnote).foregroundStyle(.secondary)
            }
        }
        .task { await store.loadWatchOptions(for: title) }
    }

    private var fallbackText: String {
        let streaming = title.apps.map(\.name) + title.otherServices
        if !streaming.isEmpty { return "Streaming on " + streaming.joined(separator: ", ") }
        return title.rentOrBuy.isEmpty ? "No US service listed."
            : "Not streaming. Rent or buy: " + title.rentOrBuy.joined(separator: ", ")
    }
}

/// One service: our app's icon (or a TV symbol), its name, how (subscription, rent $3.99…), and ↗.
struct WatchRow: View {
    let option: WatchOption

    var body: some View {
        HStack(spacing: 10) {
            Group {
                if let app = StreamingApp.forWatchmodeService(option.name) {
                    AppIcon(app: app)
                } else {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(Color("CardBackground"))
                        .overlay(Image(systemName: "play.tv").font(.footnote))
                }
            }
            .frame(width: 32, height: 32)
            Text(option.name).font(.subheadline.weight(.medium)).foregroundStyle(.primary)
            Spacer()
            Text(option.detail).font(.caption).foregroundStyle(.secondary)
            Image(systemName: "arrow.up.right").font(.caption)
        }
        .singleLineButton()
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
    }
}

/// Six boxes in Google's order: Rotten Tomatoes critics (Tomatometer) and audience (Popcornmeter), IMDb,
/// Metascore, Metacritic users, Letterboxd. "–" means no score yet. Each box opens the site.
struct RatingsGrid: View {
    let name: String
    let ratings: Ratings?

    var body: some View {
        let r = ratings ?? Ratings()
        let search = Net.encoded(name)
        let tomatoes = r.rottenTomatoesPage ?? URL(string: "https://www.rottentomatoes.com/search?search=" + search)
        let imdb = r.imdbPage ?? URL(string: "https://www.imdb.com/find/?q=" + search)
        let metacritic = URL(string: "https://www.metacritic.com/search/\(search)/")
        let letterboxd = URL(string: "https://letterboxd.com/search/\(search)/")

        VStack(spacing: 8) {
            HStack(spacing: 8) {
                box("Tomatometer", r.tomatometer.map { "\(Int($0))%" },
                    RatingQuality(r.tomatometer, good: 75, mixed: 60), RatingText.count(r.criticsCount, "Review"), tomatoes)
                box("Popcornmeter", r.popcornmeter.map { "\(Int($0))%" },
                    RatingQuality(r.popcornmeter, good: 75, mixed: 60), RatingText.count(r.audienceCount, "Rating", plus: true), tomatoes)
                box("IMDb", r.imdb.map { Ratings.one($0) + "/10" },
                    RatingQuality(r.imdb, good: 7.5, mixed: 6), RatingText.count(r.imdbCount, "Rating"), imdb)
            }
            HStack(spacing: 8) {
                box("Metascore", r.metascore.map { "\(Int($0))" },
                    RatingQuality(r.metascore, good: 75, mixed: 50), "Critics", metacritic)
                box("MC Users", r.metacriticUser.map { Ratings.one($0) + "/10" },
                    RatingQuality(r.metacriticUser, good: 7.5, mixed: 5), "Users", metacritic)
                box("Letterboxd", r.letterboxd.map { Ratings.one($0) + "/5" },
                    RatingQuality(r.letterboxd, good: 3.5, mixed: 2.75), RatingText.count(r.letterboxdCount, "Rating"), letterboxd)
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.xLarge)   // equal boxes on one line
        .redacted(reason: ratings == nil && TitleFinder.hasScores ? .placeholder : [])
    }

    private func color(_ quality: RatingQuality) -> Color {
        switch quality {
        case .good: return .green
        case .mixed: return .yellow
        case .bad: return .red
        }
    }

    @ViewBuilder
    private func box(_ name: String, _ score: String?, _ quality: RatingQuality?, _ detail: String?,
                     _ page: URL?) -> some View {
        let label = VStack(spacing: 2) {
            Text(name).font(.caption)
            HStack(spacing: 5) {
                if let quality {
                    Circle().fill(color(quality)).frame(width: 10, height: 10)
                        .overlay(Circle().strokeBorder(Color.primary.opacity(0.25), lineWidth: 1))
                }
                Text(score ?? "–").font(.headline)
            }
            Text(score == nil ? " " : detail ?? " ").font(.caption2)
        }
        .singleLineButton()
        .padding(.horizontal, 5)
        .frame(maxWidth: .infinity, minHeight: 66)
        if let page {
            Link(destination: page) { label }
                .buttonStyle(SoftButtonStyle(shape: RoundedRectangle(cornerRadius: 10)))
                .accessibilityLabel([name, score ?? "no score", quality?.rawValue, score == nil ? nil : detail]
                    .compactMap { $0 }.joined(separator: ", "))
                .accessibilityHint("Opens the page")
        } else {
            label.background(Color("ButtonFill"), in: RoundedRectangle(cornerRadius: 10))
        }
    }
}

/// Data credits, required by TMDB's and Watchmode's terms.
struct Credits: View {
    var body: some View {
        Text("Title data from TMDB, streaming services from JustWatch, new releases from Watchmode"
             + (TitleFinder.hasScores ? ", scores from MDBList" : "")
             + ". This product uses the TMDB API but is not endorsed or certified by TMDB.")
            .font(.caption2)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
    }
}
