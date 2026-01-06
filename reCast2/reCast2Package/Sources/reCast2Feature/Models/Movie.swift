import Foundation

struct Movie: MediaItem, Codable, Identifiable, Sendable {
    let id: Int
    let title: String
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

struct Genre: Codable, Identifiable, Sendable {
    let id: Int
    let name: String
}
