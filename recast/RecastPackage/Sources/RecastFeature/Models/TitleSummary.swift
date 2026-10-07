import Foundation

/// The header line and the Details rows for title pages.
enum TitleSummary {
    /// "2017 · 2h 11m · PG-13", or "Coming Dec 15, 2027 · PG-13" before release.
    /// `releaseDate` overrides TMDB's primary date, e.g. with the local theatrical date.
    static func movieLine(_ movie: Movie, releaseDate: String? = nil, certification: String?, today: Date = Date()) -> String? {
        let date = releaseDate ?? movie.releaseDate
        let when = DateUtils.isInFuture(date, relativeTo: today)
            ? DateUtils.formattedDate(date).map { "Coming \($0)" }
            : DateUtils.formatYear(date)
        let parts = [when, MediaFormat.runtime(minutes: movie.runtime), certification].compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    /// "1994–2004 · 10 Seasons · NBC · TV-14".
    static func tvLine(_ show: TVShow, contentRating: String?) -> String? {
        let parts = [show.yearSpan, MediaFormat.seasonCount(show.numberOfSeasons), show.mainNetwork, contentRating]
            .compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    struct Fact: Identifiable, Equatable {
        let label: String
        let value: String
        var id: String { label }
    }

    static func movieFacts(_ movie: Movie, releaseDate: String? = nil, locale: Locale = .current) -> [Fact] {
        var facts: [Fact] = []
        if let date = DateUtils.formattedDate(releaseDate ?? movie.releaseDate) {
            facts.append(Fact(label: "Released", value: date))
        }
        if let status = movie.status, !status.isEmpty {
            facts.append(Fact(label: "Status", value: status))
        }
        if let original = movie.originalTitle, !original.isEmpty, original != movie.title {
            facts.append(Fact(label: "Original Title", value: original))
        }
        if let code = movie.originalLanguage, let language = locale.localizedString(forLanguageCode: code) {
            facts.append(Fact(label: "Language", value: language))
        }
        if let studios = movie.productionCompanies?.prefix(3).map(\.name), !studios.isEmpty {
            facts.append(Fact(label: studios.count == 1 ? "Studio" : "Studios", value: studios.joined(separator: ", ")))
        }
        if let budget = movie.budget, budget > 0 {
            facts.append(Fact(label: "Budget", value: dollars(budget, locale: locale)))
        }
        if let revenue = movie.revenue, revenue > 0 {
            facts.append(Fact(label: "Revenue", value: dollars(revenue, locale: locale)))
        }
        return facts
    }

    static func tvFacts(_ show: TVShow) -> [Fact] {
        var facts: [Fact] = []
        if let date = DateUtils.formattedDate(show.firstAirDate) {
            facts.append(Fact(label: "First Aired", value: date))
        }
        if let status = show.status, !status.isEmpty {
            facts.append(Fact(label: "Status", value: status))
        }
        if let episodes = show.numberOfEpisodes, episodes > 0 {
            facts.append(Fact(label: "Episodes", value: "\(episodes)"))
        }
        if let length = show.episodeLength {
            facts.append(Fact(label: "Episode Length", value: length))
        }
        if let original = show.originalName, !original.isEmpty, original != show.name {
            facts.append(Fact(label: "Original Title", value: original))
        }
        return facts
    }

    /// TMDB reports budgets and revenue in US dollars, whatever the device's currency.
    static func dollars(_ value: Int, locale: Locale = .current) -> String {
        value.formatted(.currency(code: "USD").precision(.fractionLength(0)).locale(locale))
    }
}
