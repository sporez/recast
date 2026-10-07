import Foundation

/// The device's language and region in TMDB's format, so titles, overviews, release dates
/// and "now playing" lists match where the user is.
enum TMDBLocale {
    /// e.g. "en-US", "fr-FR", from the user's first preferred language and region.
    static var language: String {
        tag(for: Locale(identifier: Locale.preferredLanguages.first ?? "en-US"), fallbackRegion: Locale.current.region?.identifier)
    }

    /// e.g. "US", "GB".
    static var region: String {
        Locale.current.region?.identifier ?? "US"
    }

    /// TMDB wants language-REGION without a script ("zh-CN", not "zh-Hans-CN").
    static func tag(for locale: Locale, fallbackRegion: String? = nil) -> String {
        let code = locale.language.languageCode?.identifier ?? "en"
        guard let region = locale.region?.identifier ?? fallbackRegion else { return code }
        return "\(code)-\(region)"
    }

    static func isEnglish(_ language: String) -> Bool {
        language.lowercased().hasPrefix("en")
    }
}

extension TMDBEndpoint {
    /// Language and region parameters for this request, using the device's settings.
    var localeQueryItems: [URLQueryItem] {
        localeQueryItems(language: TMDBLocale.language, region: TMDBLocale.region)
    }

    /// Content requests get the language; movie lists that depend on release dates also get
    /// the region. Account, list, auth and configuration requests get neither.
    func localeQueryItems(language: String, region: String) -> [URLQueryItem] {
        switch self {
        case .paged(let base, _):
            return base.localeQueryItems(language: language, region: region)
        case .movieDetailsInEnglish, .tvDetailsInEnglish:
            return [URLQueryItem(name: "language", value: "en-US")]
        case .popularMovies, .topRatedMovies, .nowPlayingMovies, .upcomingMovies, .discoverMovies, .searchMovies:
            return [URLQueryItem(name: "language", value: language), URLQueryItem(name: "region", value: region)]
        case .trendingMovies, .trendingTV, .popularTV, .topRatedTV, .onTheAirTV, .airingTodayTV, .discoverTV,
             .movieDetails, .tvDetails, .tvSeasonDetails, .search, .searchTV, .searchPeople,
             .similarMovies, .similarTV, .movieRecommendations, .tvRecommendations,
             .personCombinedCredits, .collection, .movieGenres, .tvGenres:
            return [URLQueryItem(name: "language", value: language)]
        case .personDetails:
            // TMDB leaves the biography blank when it has none in the language; English is better
            return []
        default:
            return []
        }
    }
}
