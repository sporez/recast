import Foundation

struct PersonCombinedCredits: Codable, Sendable {
    let cast: [PersonCreditItem]
    let crew: [PersonCreditItem]

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        cast = try c.decodeIfPresent(LossyArray<PersonCreditItem>.self, forKey: .cast)?.elements ?? []
        crew = try c.decodeIfPresent(LossyArray<PersonCreditItem>.self, forKey: .crew)?.elements ?? []
    }

    private enum CodingKeys: String, CodingKey {
        case cast, crew
    }
}

struct PersonCreditItem: Codable, Identifiable, Sendable, MediaItem {
    let id: Int
    let title: String?
    let name: String? // For TV shows
    let posterPath: String?
    let backdropPath: String?
    let overview: String
    let voteAverage: Double
    let releaseDate: String?
    let firstAirDate: String?
    let mediaType: String?
    let character: String?
    /// Crew credits only, e.g. "Director"
    let job: String?
    /// Crew credits only, e.g. "Directing"; cast credits count as Acting
    let department: String?
    let voteCount: Int
    let popularity: Double
    let genreIds: [Int]
    /// TV credits: episodes this person appears in or worked on
    let episodeCount: Int?
    let creditId: String?
    
    // MediaItem Protocol Compliance
    var titleOrName: String { title ?? name ?? "Unknown" }
    var releaseDateOrFirstAirDate: String? { releaseDate ?? firstAirDate }
    
    // Helper for determining type since API returns "movie" or "tv" string
    var type: MediaType {
        if mediaType == "tv" { return .tv }
        return .movie
    }
    
    // Helper to filter out items without enough info
    var isValid: Bool {
        return (title != nil || name != nil) && mediaType != nil
    }

    enum CodingKeys: String, CodingKey {
        case id, title, name, overview, character, job, department, popularity
        case posterPath = "poster_path"
        case backdropPath = "backdrop_path"
        case voteAverage = "vote_average"
        case voteCount = "vote_count"
        case releaseDate = "release_date"
        case firstAirDate = "first_air_date"
        case mediaType = "media_type"
        case genreIds = "genre_ids"
        case episodeCount = "episode_count"
        case creditId = "credit_id"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(Int.self, forKey: .id)
        title = try c.decodeIfPresent(String.self, forKey: .title)
        name = try c.decodeIfPresent(String.self, forKey: .name)
        posterPath = try c.decodeIfPresent(String.self, forKey: .posterPath)
        backdropPath = try c.decodeIfPresent(String.self, forKey: .backdropPath)
        overview = try c.decodeIfPresent(String.self, forKey: .overview) ?? ""
        voteAverage = try c.decodeIfPresent(Double.self, forKey: .voteAverage) ?? 0
        releaseDate = try c.decodeIfPresent(String.self, forKey: .releaseDate)
        firstAirDate = try c.decodeIfPresent(String.self, forKey: .firstAirDate)
        mediaType = try c.decodeIfPresent(String.self, forKey: .mediaType)
        character = try c.decodeIfPresent(String.self, forKey: .character)
        job = try c.decodeIfPresent(String.self, forKey: .job)
        department = try c.decodeIfPresent(String.self, forKey: .department)
        voteCount = try c.decodeIfPresent(Int.self, forKey: .voteCount) ?? 0
        popularity = try c.decodeIfPresent(Double.self, forKey: .popularity) ?? 0
        genreIds = try c.decodeIfPresent([Int].self, forKey: .genreIds) ?? []
        episodeCount = try c.decodeIfPresent(Int.self, forKey: .episodeCount)
        creditId = try c.decodeIfPresent(String.self, forKey: .creditId)
    }
}

extension PersonCreditItem {
    /// TMDB genre ids for talk shows and news.
    static let talkAndNewsGenres: Set<Int> = [10767, 10763]

    /// Appearing as oneself (interviews, documentaries, archive footage) rather than a role.
    var isSelfAppearance: Bool {
        guard let character = character?.lowercased(), !character.isEmpty else { return false }
        return character.contains("archive footage")
            || character.range(of: #"\b(self|himself|herself|themselves)\b"#, options: .regularExpression) != nil
    }

    var isTalkOrNews: Bool {
        !Set(genreIds).isDisjoint(with: Self.talkAndNewsGenres)
    }
}
