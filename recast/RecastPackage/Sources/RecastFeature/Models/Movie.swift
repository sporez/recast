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
