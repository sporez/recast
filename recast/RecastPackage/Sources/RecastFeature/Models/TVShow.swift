import Foundation

struct TVShow: MediaItem, Codable, Identifiable, Sendable {
    let id: Int
    let name: String
    let overview: String
    let posterPath: String?
    let backdropPath: String?
    let firstAirDate: String?
    let voteAverage: Double
    let voteCount: Int
    let popularity: Double
    let genreIds: [Int]?
    
    // Detail specific
    let numberOfSeasons: Int?
    let numberOfEpisodes: Int?
    let seasons: [Season]?
    let genres: [Genre]?
    let status: String?
    let tagline: String?
    let homepage: String?
    var imdbId: String? // To be populated from external_ids call
    
    var titleOrName: String { name }
    var releaseDateOrFirstAirDate: String? { firstAirDate }

    enum CodingKeys: String, CodingKey {
        case id, name, overview, popularity
        case posterPath = "poster_path"
        case backdropPath = "backdrop_path"
        case firstAirDate = "first_air_date"
        case voteAverage = "vote_average"
        case voteCount = "vote_count"
        case genreIds = "genre_ids"
        case numberOfSeasons = "number_of_seasons"
        case numberOfEpisodes = "number_of_episodes"
        case seasons, genres, status, tagline, homepage
    }
}

struct Season: Codable, Identifiable, Sendable {
    let id: Int
    let name: String
    let overview: String?
    let posterPath: String?
    let seasonNumber: Int
    let episodeCount: Int?
    let airDate: String?
    let episodes: [Episode]?
    
    enum CodingKeys: String, CodingKey {
        case id, name, overview
        case posterPath = "poster_path"
        case seasonNumber = "season_number"
        case episodeCount = "episode_count"
        case airDate = "air_date"
        case episodes
    }
}

struct Episode: Codable, Identifiable, Sendable {
    let id: Int
    let name: String
    let overview: String
    let stillPath: String?
    let episodeNumber: Int
    let airDate: String?
    let voteAverage: Double
    let runtime: Int?
    
    enum CodingKeys: String, CodingKey {
        case id, name, overview
        case stillPath = "still_path"
        case episodeNumber = "episode_number"
        case airDate = "air_date"
        case voteAverage = "vote_average"
        case runtime = "runtime"
    }
}
