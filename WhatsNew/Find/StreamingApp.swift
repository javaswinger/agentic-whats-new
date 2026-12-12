import Foundation

/// The streaming apps we use: TV Remote's five (`BoxApp`, without the box links), plus four we use
/// sometimes. Only each service's own app counts, not the same service sold through Amazon,
/// Apple TV or Roku channels.
struct StreamingApp: Identifiable, Hashable {
    let name: String
    /// Image file downloaded by scripts/fetch_app_icons.sh (may be missing; then the name shows).
    let icon: String
    /// TMDB's numbers for this service's subscription, free and ad-supported plans.
    let tmdbProviders: Set<Int>
    /// Watchmode service names that mean this app, simplified (see `simplified`).
    let watchmodeNames: Set<String>

    var id: String { name }

    static let all = [
        StreamingApp(name: "Netflix", icon: "icon-netflix.jpg", tmdbProviders: [8, 1796],
                     watchmodeNames: ["netflix"]),
        StreamingApp(name: "Hulu", icon: "icon-hulu.jpg", tmdbProviders: [15],
                     watchmodeNames: ["hulu"]),
        StreamingApp(name: "Prime", icon: "icon-prime.jpg", tmdbProviders: [9, 613, 2100],
                     watchmodeNames: ["primevideo", "amazonprimevideo", "amazonprime"]),
        StreamingApp(name: "Apple TV", icon: "icon-appletv.jpg", tmdbProviders: [350],
                     watchmodeNames: ["appletv", "appletvplus"]),
        StreamingApp(name: "YouTube", icon: "icon-youtube.jpg", tmdbProviders: [192, 235],
                     watchmodeNames: ["youtube", "youtubepremium"]),
        // Used sometimes, but selected from the start like the five. TMDB numbers checked against its US provider list, December 2026.
        StreamingApp(name: "Disney+", icon: "icon-disneyplus.jpg", tmdbProviders: [337],
                     watchmodeNames: ["disney"]),
        StreamingApp(name: "HBO Max", icon: "icon-hbomax.jpg", tmdbProviders: [1899],
                     watchmodeNames: ["hbomax", "max"]),
        StreamingApp(name: "Paramount+", icon: "icon-paramountplus.jpg", tmdbProviders: [2303, 2616],
                     watchmodeNames: ["paramount", "paramountplus", "paramountwithshowtime"]),
        StreamingApp(name: "Peacock", icon: "icon-peacock.jpg", tmdbProviders: [386, 387],
                     watchmodeNames: ["peacock", "peacockpremium", "peacockpremiumplus"])
    ]

    /// Lowercase letters and digits only: "AppleTV+" and "Apple TV+" both become "appletv".
    static func simplified(_ name: String) -> String {
        String(name.lowercased().filter { $0.isLetter || $0.isNumber })
    }

    /// The same service under Watchmode's and TMDB's different names: "AMC+" and "AMC Plus", or
    /// "Shudder (Via Amazon Prime)" and "Shudder Amazon Channel".
    static func comparable(_ name: String) -> String {
        simplified(name.replacingOccurrences(of: "+", with: "plus"))
            .replacingOccurrences(of: "viaamazonprime", with: "amazonchannel")
            .replacingOccurrences(of: "viaappletv", with: "appletvchannel")
    }

    /// Which of our apps a Watchmode service is, if any.
    static func forWatchmodeService(_ name: String) -> StreamingApp? {
        let key = simplified(name)
        return all.first { $0.watchmodeNames.contains(key) }
    }
}
