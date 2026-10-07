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
    let createdBy: [Creator]?
    let networks: [Network]?
    let lastAirDate: String?
    let nextEpisodeToAir: EpisodeSummary?
    let lastEpisodeToAir: EpisodeSummary?
    let episodeRunTime: [Int]?
    let inProduction: Bool?
    var imdbId: String? // Filled in from external_ids
    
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
        case seasons, genres, status, tagline, homepage, networks
        case createdBy = "created_by"
        case lastAirDate = "last_air_date"
        case nextEpisodeToAir = "next_episode_to_air"
        case lastEpisodeToAir = "last_episode_to_air"
        case episodeRunTime = "episode_run_time"
        case inProduction = "in_production"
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
        createdBy = try c.decodeIfPresent(LossyArray<Creator>.self, forKey: .createdBy)?.elements
        networks = try c.decodeIfPresent(LossyArray<Network>.self, forKey: .networks)?.elements
        lastAirDate = try c.decodeIfPresent(String.self, forKey: .lastAirDate)
        nextEpisodeToAir = try? c.decodeIfPresent(EpisodeSummary.self, forKey: .nextEpisodeToAir)
        lastEpisodeToAir = try? c.decodeIfPresent(EpisodeSummary.self, forKey: .lastEpisodeToAir)
        episodeRunTime = try c.decodeIfPresent([Int].self, forKey: .episodeRunTime)
        inProduction = try c.decodeIfPresent(Bool.self, forKey: .inProduction)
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

/// Someone credited with creating a show.
struct Creator: Codable, Identifiable, Sendable {
    let id: Int
    let name: String
    let profilePath: String?

    enum CodingKeys: String, CodingKey {
        case id, name
        case profilePath = "profile_path"
    }
}

/// The channel or service a show airs on.
struct Network: Codable, Identifiable, Sendable {
    let id: Int
    let name: String
}

/// The next or most recent episode of a show.
struct EpisodeSummary: Codable, Sendable {
    let id: Int
    let name: String
    let airDate: String?
    let seasonNumber: Int
    let episodeNumber: Int
    let runtime: Int?

    enum CodingKeys: String, CodingKey {
        case id, name, runtime
        case airDate = "air_date"
        case seasonNumber = "season_number"
        case episodeNumber = "episode_number"
    }
}

extension TVShow {
    /// Still making new episodes, so the newest season is the likely one to open.
    var isOngoing: Bool {
        status == "Returning Series" || status == "In Production" || inProduction == true
    }

    /// "1994–2004" for an ended show, "2022–" while it's still going, "2019" for a single year.
    var yearSpan: String? {
        guard let start = DateUtils.formatYear(firstAirDate) else { return nil }
        if isOngoing { return "\(start)–" }
        guard let end = DateUtils.formatYear(lastAirDate), end != start else { return start }
        return "\(start)–\(end)"
    }

    /// The main network, e.g. "NBC".
    var mainNetwork: String? {
        networks?.first?.name
    }

    /// Typical episode length, e.g. "22m".
    var episodeLength: String? {
        let typical = episodeRunTime?.first { $0 > 0 } ?? lastEpisodeToAir?.runtime
        return MediaFormat.runtime(minutes: typical)
    }
}

/// TV content ratings by country (e.g. "TV-14" in the US).
struct ContentRatingsResponse: Codable, Sendable {
    struct Rating: Codable, Sendable {
        let country: String
        let rating: String

        enum CodingKeys: String, CodingKey {
            case country = "iso_3166_1"
            case rating
        }
    }

    let results: [Rating]

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        results = try c.decodeIfPresent(LossyArray<Rating>.self, forKey: .results)?.elements ?? []
    }

    enum CodingKeys: String, CodingKey {
        case results
    }

    /// The rating for a country, falling back to the US; nil when neither has one.
    func rating(for region: String) -> String? {
        for country in [region, "US"] {
            if let rating = results.first(where: { $0.country == country && !$0.rating.isEmpty })?.rating {
                return rating
            }
        }
        return nil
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
    let voteCount: Int
    let runtime: Int?
    let seasonNumber: Int?
    let guestStars: [CastMember]
    let crew: [CrewMember]

    enum CodingKeys: String, CodingKey {
        case id, name, overview, crew
        case stillPath = "still_path"
        case episodeNumber = "episode_number"
        case seasonNumber = "season_number"
        case airDate = "air_date"
        case voteAverage = "vote_average"
        case voteCount = "vote_count"
        case runtime = "runtime"
        case guestStars = "guest_stars"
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
        voteCount = try c.decodeIfPresent(Int.self, forKey: .voteCount) ?? 0
        runtime = try c.decodeIfPresent(Int.self, forKey: .runtime)
        seasonNumber = try c.decodeIfPresent(Int.self, forKey: .seasonNumber)
        // The season response lists each episode's guest stars and crew, so the episode
        // screen needs no extra request
        guestStars = try c.decodeIfPresent(LossyArray<CastMember>.self, forKey: .guestStars)?.elements ?? []
        crew = try c.decodeIfPresent(LossyArray<CrewMember>.self, forKey: .crew)?.elements ?? []
    }
}

/// "Next episode" / "Last aired" line for shows still in production.
struct EpisodeAiringInfo: Equatable, Sendable {
    let label: String
    let detail: String

    /// nil for ended shows (their year span already says when they aired). The episode
    /// title is left out when the spoiler setting hides episode titles.
    init?(show: TVShow, hidesEpisodeTitles: Bool, locale: Locale = .current) {
        guard show.isOngoing else { return nil }
        func describe(_ episode: EpisodeSummary, withWeekday: Bool) -> String {
            var parts = ["S\(episode.seasonNumber) E\(episode.episodeNumber)"]
            if !hidesEpisodeTitles, !episode.name.isEmpty {
                parts.append("\u{201C}\(episode.name)\u{201D}")
            }
            if let date = episode.airDate.flatMap({ DateUtils.inputFormatter.date(from: $0) }) {
                let style = withWeekday
                    ? date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day().locale(locale))
                    : date.formatted(.dateTime.month(.abbreviated).day().year().locale(locale))
                parts.append(style)
            }
            return parts.joined(separator: " · ")
        }
        if let next = show.nextEpisodeToAir {
            label = "Next episode"
            detail = describe(next, withWeekday: true)
        } else if let last = show.lastEpisodeToAir {
            label = "Last aired"
            detail = describe(last, withWeekday: false)
        } else {
            return nil
        }
    }
}
