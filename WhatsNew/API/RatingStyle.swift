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
