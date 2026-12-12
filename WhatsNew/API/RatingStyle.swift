import Foundation

/// Same thresholds and wording as TV Remote's Find it.
enum RatingQuality: String {
    case good, mixed, bad

    /// Rotten Tomatoes 75% / 60% ("fresh" is 60%). IMDb 7.5 / 6. Metascore 75 / 50 (Metacritic's own bands
    /// are 61 and 40; 75/50 matches the colors used elsewhere here). Letterboxd 3.5 / 2.75.
    init?(_ score: Double?, good: Double, mixed: Double) {
        guard let score else { return nil }
        self = score >= good ? .good : score >= mixed ? .mixed : .bad
    }
}

enum RatingText {
    /// "207 Reviews", "250K+ Ratings". Rotten Tomatoes rounds big audience counts down, hence "+".
    static func count(_ number: Int?, _ noun: String, plus: Bool = false) -> String? {
        guard let number, number > 0 else { return nil }
        let plus = plus && number >= 50
        let text = number < 10_000 ? number.formatted() : number.formatted(.number.notation(.compactName))
        return "\(text)\(plus ? "+" : "") \(noun)\(number == 1 && !plus ? "" : "s")"
    }
}

/// Worth watching? Follows the stars, so the two never disagree.
enum Verdict: String {
    case watch = "Watch", maybe = "Maybe", skip = "Don't bother"

    init(stars: Double) {
        self = stars >= 4 ? .watch : stars >= 3 ? .maybe : .skip
    }
}

extension Ratings {
    /// Every score there is, out of 100, with how many people gave it (nil when the site doesn't say).
    private var scores: [(value: Double, count: Int?)] {
        [(tomatometer, 1, criticsCount), (popcornmeter, 1, audienceCount), (imdb, 10, imdbCount),
         (metascore, 1, metascoreCount), (metacriticUser, 10, metacriticUserCount),
         (letterboxd, 20, letterboxdCount)]
            .compactMap { (score: Double?, scale: Double, count: Int?) in score.map { ($0 * scale, count) } }
    }

    /// Plain average of the scores, 0–100; each site counts the same. Weights would go here.
    var average: Double? {
        scores.isEmpty ? nil : scores.map(\.value).reduce(0, +) / Double(scores.count)
    }

    /// The average as 0–5 stars, to the nearest half: five full stars is 100%.
    var stars: Double? { average.map { ($0 / 10).rounded() / 2 } }

    var verdict: Verdict? { stars.map(Verdict.init(stars:)) }

    /// "2,612+ Ratings": reviews and ratings from every site. "+" when a site didn't give its count.
    var countText: String? {
        let total = scores.compactMap(\.count).reduce(0, +)
        return RatingText.count(total, "Rating", plus: scores.contains { $0.count == nil })
    }
}
