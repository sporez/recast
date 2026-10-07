import Foundation

struct TVShow: MediaItem, Codable, Identifiable, Sendable {
    let id: Int
    let name: String
    let originalName: String?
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
        case originalName = "original_name"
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

extension TVShow {
    // TMDB occasionally omits or nulls these for obscure titles
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(Int.self, forKey: .id)
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? ""
        originalName = try c.decodeIfPresent(String.self, forKey: .originalName)
        overview = try c.decodeIfPresent(String.self, forKey: .overview) ?? ""
        posterPath = try c.decodeIfPresent(String.self, forKey: .posterPath)
        backdropPath = try c.decodeIfPresent(String.self, forKey: .backdropPath)
        firstAirDate = try c.decodeIfPresent(String.self, forKey: .firstAirDate)
        voteAverage = try c.decodeIfPresent(Double.self, forKey: .voteAverage) ?? 0
        voteCount = try c.decodeIfPresent(Int.self, forKey: .voteCount) ?? 0
        popularity = try c.decodeIfPresent(Double.self, forKey: .popularity) ?? 0
        genreIds = try c.decodeIfPresent([Int].self, forKey: .genreIds)
        numberOfSeasons = try c.decodeIfPresent(Int.self, forKey: .numberOfSeasons)
        numberOfEpisodes = try c.decodeIfPresent(Int.self, forKey: .numberOfEpisodes)
        seasons = try c.decodeIfPresent([Season].self, forKey: .seasons)
        genres = try c.decodeIfPresent([Genre].self, forKey: .genres)
        status = try c.decodeIfPresent(String.self, forKey: .status)
        tagline = try c.decodeIfPresent(String.self, forKey: .tagline)
        homepage = try c.decodeIfPresent(String.self, forKey: .homepage)
        imdbId = nil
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

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(Int.self, forKey: .id)
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? ""
        overview = try c.decodeIfPresent(String.self, forKey: .overview)
        posterPath = try c.decodeIfPresent(String.self, forKey: .posterPath)
        seasonNumber = try c.decode(Int.self, forKey: .seasonNumber)
        episodeCount = try c.decodeIfPresent(Int.self, forKey: .episodeCount)
        airDate = try c.decodeIfPresent(String.self, forKey: .airDate)
        episodes = try c.decodeIfPresent(LossyArray<Episode>.self, forKey: .episodes)?.elements
    }
}

extension TVShow {
    /// Still making new episodes, so the newest season is the likely one to open.
    var isOngoing: Bool {
        status == "Returning Series" || status == "In Production"
    }
}

extension [Season] {
    /// Regular seasons in order, with Specials (season 0) last instead of first.
    var displayOrder: [Season] {
        filter { $0.seasonNumber > 0 }.sorted { $0.seasonNumber < $1.seasonNumber }
            + filter { $0.seasonNumber <= 0 }
    }

    /// The newest regular season that has started airing.
    func latestAired(asOf today: Date = Date()) -> Season? {
        filter { season in
            guard season.seasonNumber > 0,
                  let airDate = season.airDate.flatMap({ DateUtils.inputFormatter.date(from: $0) }) else { return false }
            return airDate <= today
        }
        .max { $0.seasonNumber < $1.seasonNumber }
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

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(Int.self, forKey: .id)
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? ""
        overview = try c.decodeIfPresent(String.self, forKey: .overview) ?? ""
        stillPath = try c.decodeIfPresent(String.self, forKey: .stillPath)
        episodeNumber = try c.decode(Int.self, forKey: .episodeNumber)
        airDate = try c.decodeIfPresent(String.self, forKey: .airDate)
        voteAverage = try c.decodeIfPresent(Double.self, forKey: .voteAverage) ?? 0
        runtime = try c.decodeIfPresent(Int.self, forKey: .runtime)
    }
}
