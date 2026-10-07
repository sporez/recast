import Foundation

/// What one search result row shows: "Dune" / "Movie · 2021 · ★ 7.8" / a second line that
/// tells same-named results apart (original title, genres, or what a person is known for).
struct SearchResultRowModel: Identifiable {
    let id: String
    let title: String
    let meta: String
    let detail: String?
    let imagePath: String?
    let isPerson: Bool
    let mediaID: Int
    let mediaType: MediaType
    let destination: MediaDestination

    init(item: SearchItem, movieGenres: [Int: String] = [:], tvGenres: [Int: String] = [:]) {
        id = item.id
        switch item {
        case .movie(let movie):
            title = movie.title
            meta = Self.meta(kind: "Movie", date: movie.releaseDate, voteAverage: movie.voteAverage, voteCount: movie.voteCount)
            detail = Self.detail(title: movie.title, originalTitle: movie.originalTitle, genreIDs: movie.genreIds, names: movieGenres)
            imagePath = movie.posterPath
            isPerson = false
            mediaID = movie.id
            mediaType = .movie
            destination = .movie(movie.id, preview: MediaPreview(title: movie.title, posterPath: movie.posterPath,
                                                                 backdropPath: movie.backdropPath, date: movie.releaseDate))
        case .tv(let show):
            title = show.name
            meta = Self.meta(kind: "TV", date: show.firstAirDate, voteAverage: show.voteAverage, voteCount: show.voteCount)
            detail = Self.detail(title: show.name, originalTitle: show.originalName, genreIDs: show.genreIds, names: tvGenres)
            imagePath = show.posterPath
            isPerson = false
            mediaID = show.id
            mediaType = .tv
            destination = .tv(show.id, preview: MediaPreview(title: show.name, posterPath: show.posterPath,
                                                             backdropPath: show.backdropPath, date: show.firstAirDate))
        case .person(let person):
            title = person.name
            meta = ["Person", person.knownForDepartment].compactMap { $0 }.joined(separator: " · ")
            let knownFor = person.knownFor.compactMap(\.titleOrName).prefix(3)
            detail = knownFor.isEmpty ? nil : "Known for " + knownFor.joined(separator: ", ")
            imagePath = person.profilePath
            isPerson = true
            mediaID = person.id
            mediaType = .person
            destination = .person(person.id)
        }
    }

    var accessibilityLabel: String {
        [title, meta, detail].compactMap { $0 }.joined(separator: ", ")
    }

    private static func meta(kind: String, date: String?, voteAverage: Double, voteCount: Int) -> String {
        var parts = [kind]
        if let year = DateUtils.formatYear(date) {
            parts.append(year)
        }
        if case .rated(let score) = ScoreDisplay(voteAverage: voteAverage, voteCount: voteCount) {
            parts.append("★ " + String(format: "%.1f", score))
        }
        return parts.joined(separator: " · ")
    }

    /// The original title when it differs (explains why "Anatomy of a Fall" matches "Dune"),
    /// otherwise up to three genres.
    private static func detail(title: String, originalTitle: String?, genreIDs: [Int]?, names: [Int: String]) -> String? {
        if let originalTitle, !originalTitle.isEmpty, originalTitle != title {
            return originalTitle
        }
        let genres = (genreIDs ?? []).compactMap { names[$0] }.prefix(3)
        return genres.isEmpty ? nil : genres.joined(separator: ", ")
    }
}
