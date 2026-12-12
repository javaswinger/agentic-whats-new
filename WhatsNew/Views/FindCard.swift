import SwiftUI

/// One title: poster, summary, the ratings Google shows, and where it streams.
/// Extracted from TV Remote's Find it card.
struct FindCard: View {
    @EnvironmentObject private var store: AppStore
    let title: FoundTitle
    /// Height of the name, summary and description, which decides where the stars go.
    @State private var textHeight: CGFloat = .infinity

    private let posterHeight: CGFloat = 108, verdictHeight: CGFloat = 40, posterGap: CGFloat = 8

    /// A short description leaves room beside the verdict, so the stars go there instead of on their own row.
    private var starsBesideVerdict: Bool {
        title.ratings?.hasAny == true && textHeight <= posterHeight + posterGap
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                VStack(spacing: posterGap) {
                    AsyncImage(url: title.posterURL) { $0.resizable().scaledToFill() } placeholder: { Color("ButtonFill") }
                        .frame(width: 72, height: posterHeight)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .accessibilityHidden(true)
                    if let verdict = title.ratings?.verdict { VerdictIcon(verdict: verdict, size: 44).frame(height: verdictHeight) }
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(title.name).font(.headline)
                    if let original = title.originalName {
                        Text(original).font(.footnote).foregroundStyle(.secondary)
                    }
                    Text(title.summary).font(.footnote).foregroundStyle(.secondary)
                    if !title.overview.isEmpty {
                        Text(title.overview).font(.footnote).fixedSize(horizontal: false, vertical: true)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { textHeight = $0 }
            }
            .overlay(alignment: .bottomLeading) {
                if starsBesideVerdict, let ratings = title.ratings {
                    StarRow(ratings: ratings, size: 22)
                        .frame(height: verdictHeight)
                        .padding(.leading, 72 + 12)   // lines up with the text
                }
            }
            if let ratings = title.ratings, ratings.hasAny {
                if !starsBesideVerdict { StarRow(ratings: ratings, size: 22) }
                RatingsGrid(name: title.name, ratings: ratings)
            } else {
                Text(title.ratings != nil ? "Not rated yet"
                     : TitleFinder.hasScores ? "Couldn't load the scores" : "Add an MDBList key for scores")
                    .font(.footnote).foregroundStyle(.secondary)
            }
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

/// One service: its icon, its name, how (subscription, rent $3.99…), and ↗.
struct WatchRow: View {
    let option: WatchOption

    var body: some View {
        HStack(spacing: 10) {
            ServiceIcon(name: option.name, serviceId: option.serviceId).frame(width: 32, height: 32)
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
/// Metascore, Metacritic users, Letterboxd. A site with no score leaves its
/// place empty, so the others never move. Each box opens the site.
struct RatingsGrid: View {
    let name: String
    let ratings: Ratings

    var body: some View {
        let r = ratings
        let search = Net.encoded(name)
        let tomatoes = r.rottenTomatoesPage ?? URL(string: "https://www.rottentomatoes.com/search?search=" + search)
        let imdb = r.imdbPage ?? URL(string: "https://www.imdb.com/find/?q=" + search)
        let metacritic = URL(string: "https://www.metacritic.com/search/\(search)/")
        let letterboxd = URL(string: "https://letterboxd.com/search/\(search)/")

        VStack(spacing: 8) {
            HStack(spacing: 8) {
                box("Tomatometer", r.tomatometer.map { "\(Int($0))%" },
                    r.tomatometer.map { $0 / 100 }, RatingQuality(r.tomatometer, good: 75, mixed: 60), RatingText.count(r.criticsCount, "Review"), tomatoes)
                box("Popcornmeter", r.popcornmeter.map { "\(Int($0))%" },
                    r.popcornmeter.map { $0 / 100 }, RatingQuality(r.popcornmeter, good: 75, mixed: 60), RatingText.count(r.audienceCount, "Rating", plus: true), tomatoes)
                box("IMDb", r.imdb.map { Ratings.one($0) + "/10" },
                    r.imdb.map { $0 / 10 }, RatingQuality(r.imdb, good: 7.5, mixed: 6), RatingText.count(r.imdbCount, "Rating"), imdb)
            }
            HStack(spacing: 8) {
                box("Metascore", r.metascore.map { "\(Int($0))" },
                    r.metascore.map { $0 / 100 }, RatingQuality(r.metascore, good: 75, mixed: 50), RatingText.count(r.metascoreCount, "Review") ?? "Critics", metacritic)
                box("MC Users", r.metacriticUser.map { Ratings.one($0) + "/10" },
                    r.metacriticUser.map { $0 / 10 }, RatingQuality(r.metacriticUser, good: 7.5, mixed: 5), RatingText.count(r.metacriticUserCount, "Rating") ?? "Users", metacritic)
                box("Letterboxd", r.letterboxd.map { Ratings.one($0) + "/5" },
                    r.letterboxd.map { $0 / 5 }, RatingQuality(r.letterboxd, good: 3.5, mixed: 2.75), RatingText.count(r.letterboxdCount, "Rating"), letterboxd)
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.xLarge)   // equal boxes on one line
    }

    private func color(_ quality: RatingQuality) -> Color {
        switch quality {
        case .good: return .green
        case .mixed: return .yellow
        case .bad: return .red
        }
    }

    @ViewBuilder
    private func box(_ name: String, _ score: String?, _ fraction: Double?, _ quality: RatingQuality?,
                     _ detail: String?, _ page: URL?) -> some View {
        let label = VStack(spacing: 2) {
            Text(name).font(.caption)
            HStack(spacing: 5) {
                if let quality, let fraction {
                    ScorePie(fraction: fraction, color: color(quality)).frame(width: 16, height: 16)
                }
                Text(score ?? " ").font(.headline)
            }
            Text(detail ?? " ").font(.caption2)
        }
        .singleLineButton()
        .padding(.horizontal, 5)
        .frame(maxWidth: .infinity, minHeight: 66)
        if score == nil {
            label.hidden()   // same size, nothing to see or tap
        } else if let page {
            Link(destination: page) { label }
                .buttonStyle(SoftButtonStyle(shape: RoundedRectangle(cornerRadius: 10)))
                .accessibilityLabel([name, score, quality?.rawValue, detail]
                    .compactMap { $0 }.joined(separator: ", "))
                .accessibilityHint("Opens the page")
        } else {
            label.background(Color("ButtonFill"), in: RoundedRectangle(cornerRadius: 10))
        }
    }
}

/// A circle filled clockwise from the top to match a score: 66% fills about two thirds.
struct ScorePie: View {
    let fraction: Double
    let color: Color

    var body: some View {
        Circle().fill(Color.primary.opacity(0.12))
            .overlay(Slice(fraction: min(max(fraction, 0), 1)).fill(color))
            .overlay(Circle().strokeBorder(Color.primary.opacity(0.35), lineWidth: 1))
            .accessibilityHidden(true)   // the score is next to it
    }

    private struct Slice: Shape {
        let fraction: Double

        func path(in rect: CGRect) -> Path {
            let center = CGPoint(x: rect.midX, y: rect.midY)
            var path = Path()
            path.move(to: center)
            path.addArc(center: center, radius: min(rect.width, rect.height) / 2, startAngle: .degrees(-90),
                        endAngle: .degrees(-90 + 360 * fraction), clockwise: false)
            path.closeSubpath()
            return path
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
