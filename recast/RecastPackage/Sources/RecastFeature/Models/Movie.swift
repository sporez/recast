import Foundation

struct Movie: MediaItem, Codable, Identifiable, Sendable {
    let id: Int
    let title: String
    let originalTitle: String?
    let overview: String
    let posterPath: String?
    let backdropPath: String?
    let releaseDate: String?
    let voteAverage: Double
    let voteCount: Int
    let popularity: Double
    let genreIds: [Int]?
    
    // Detail specific
    let runtime: Int?
    let genres: [Genre]?
    let status: String?
    let tagline: String?
    let budget: Int?
    let revenue: Int?
    let imdbId: String?
    let homepage: String?
    let belongsToCollection: CollectionSummary?
    let originalLanguage: String?
    let productionCompanies: [Company]?
    
    var titleOrName: String { title }
    var releaseDateOrFirstAirDate: String? { releaseDate }

    enum CodingKeys: String, CodingKey {
        case id, title, overview, popularity
        case originalTitle = "original_title"
        case posterPath = "poster_path"
        case backdropPath = "backdrop_path"
        case releaseDate = "release_date"
        case voteAverage = "vote_average"
        case voteCount = "vote_count"
        case genreIds = "genre_ids"
        case runtime, genres, status, tagline, budget, revenue
        case imdbId = "imdb_id"
        case homepage
        case belongsToCollection = "belongs_to_collection"
        case originalLanguage = "original_language"
        case productionCompanies = "production_companies"
    }
}

extension Movie {
    // TMDB occasionally omits or nulls these for obscure titles
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(Int.self, forKey: .id)
        title = try c.decodeIfPresent(String.self, forKey: .title) ?? ""
        originalTitle = try c.decodeIfPresent(String.self, forKey: .originalTitle)
        overview = try c.decodeIfPresent(String.self, forKey: .overview) ?? ""
        posterPath = try c.decodeIfPresent(String.self, forKey: .posterPath)
        backdropPath = try c.decodeIfPresent(String.self, forKey: .backdropPath)
        releaseDate = try c.decodeIfPresent(String.self, forKey: .releaseDate)
        voteAverage = try c.decodeIfPresent(Double.self, forKey: .voteAverage) ?? 0
        voteCount = try c.decodeIfPresent(Int.self, forKey: .voteCount) ?? 0
        popularity = try c.decodeIfPresent(Double.self, forKey: .popularity) ?? 0
        genreIds = try c.decodeIfPresent([Int].self, forKey: .genreIds)
        runtime = try c.decodeIfPresent(Int.self, forKey: .runtime)
        genres = try c.decodeIfPresent([Genre].self, forKey: .genres)
        status = try c.decodeIfPresent(String.self, forKey: .status)
        tagline = try c.decodeIfPresent(String.self, forKey: .tagline)
        budget = try c.decodeIfPresent(Int.self, forKey: .budget)
        revenue = try c.decodeIfPresent(Int.self, forKey: .revenue)
        imdbId = try c.decodeIfPresent(String.self, forKey: .imdbId)
        homepage = try c.decodeIfPresent(String.self, forKey: .homepage)
        belongsToCollection = try? c.decodeIfPresent(CollectionSummary.self, forKey: .belongsToCollection)
        originalLanguage = try c.decodeIfPresent(String.self, forKey: .originalLanguage)
        productionCompanies = try c.decodeIfPresent(LossyArray<Company>.self, forKey: .productionCompanies)?.elements
    }
}

struct Genre: Codable, Identifiable, Sendable {
    let id: Int
    let name: String
}

/// TMDB's genre list for movies or TV, used to name `genre_ids` in search results.
struct GenreListResponse: Codable, Sendable {
    let genres: [Genre]

    var namesByID: [Int: String] {
        Dictionary(genres.map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first })
    }
}

/// The franchise a movie belongs to, e.g. "Thor Collection".
struct CollectionSummary: Codable, Identifiable, Sendable {
    let id: Int
    let name: String
    let posterPath: String?
    let backdropPath: String?

    enum CodingKeys: String, CodingKey {
        case id, name
        case posterPath = "poster_path"
        case backdropPath = "backdrop_path"
    }
}

/// A production company.
struct Company: Codable, Identifiable, Sendable {
    let id: Int
    let name: String
}

/// A movie's release dates and certifications by country.
struct ReleaseDatesResponse: Codable, Sendable {
    struct Country: Codable, Sendable {
        let country: String
        let releaseDates: [Release]

        enum CodingKeys: String, CodingKey {
            case country = "iso_3166_1"
            case releaseDates = "release_dates"
        }

        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            country = try c.decode(String.self, forKey: .country)
            releaseDates = try c.decodeIfPresent(LossyArray<Release>.self, forKey: .releaseDates)?.elements ?? []
        }
    }

    struct Release: Codable, Sendable {
        let certification: String?
        let releaseDate: String?
        /// 1 premiere, 2 limited theatrical, 3 theatrical, 4 digital, 5 physical, 6 TV
        let type: Int?

        enum CodingKeys: String, CodingKey {
            case certification, type
            case releaseDate = "release_date"
        }
    }

    let results: [Country]

    enum CodingKeys: String, CodingKey {
        case results
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        results = try c.decodeIfPresent(LossyArray<Country>.self, forKey: .results)?.elements ?? []
    }

    /// The local theatrical release date (yyyy-MM-dd) for a country, if TMDB has one.
    func localReleaseDate(for region: String) -> String? {
        let releases = results.first { $0.country == region }?.releaseDates ?? []
        let preferred = releases.first { $0.type == 3 } ?? releases.first { $0.type == 2 }
        guard let date = preferred?.releaseDate, date.count >= 10 else { return nil }
        return String(date.prefix(10))
    }

    /// The certification (e.g. "PG-13") for a country, preferring the theatrical release,
    /// falling back to the US; nil when neither has one.
    func certification(for region: String) -> String? {
        for country in [region, "US"] {
            let releases = results.first { $0.country == country }?.releaseDates ?? []
            let rated = releases.filter { !($0.certification ?? "").isEmpty }
            let preferred = rated.first { $0.type == 3 } ?? rated.first
            if let certification = preferred?.certification {
                return certification
            }
        }
        return nil
    }
}

/// A franchise and its films, from /collection/{id}.
struct CollectionDetails: Codable, Sendable {
    let id: Int
    let name: String
    let overview: String?
    let posterPath: String?
    let backdropPath: String?
    let parts: [Movie]

    enum CodingKeys: String, CodingKey {
        case id, name, overview, parts
        case posterPath = "poster_path"
        case backdropPath = "backdrop_path"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(Int.self, forKey: .id)
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? ""
        overview = try c.decodeIfPresent(String.self, forKey: .overview)
        posterPath = try c.decodeIfPresent(String.self, forKey: .posterPath)
        backdropPath = try c.decodeIfPresent(String.self, forKey: .backdropPath)
        parts = try c.decodeIfPresent(LossyArray<Movie>.self, forKey: .parts)?.elements ?? []
    }

    /// The films in release order; announced films without a date go last.
    var partsInReleaseOrder: [Movie] {
        parts.sorted { lhs, rhs in
            switch (lhs.releaseDate.flatMap(nonEmpty), rhs.releaseDate.flatMap(nonEmpty)) {
            case let (l?, r?): l < r
            case (_?, nil): true
            case (nil, _?): false
            case (nil, nil): lhs.title < rhs.title
            }
        }
    }

    private func nonEmpty(_ value: String) -> String? {
        value.isEmpty ? nil : value
    }
}
