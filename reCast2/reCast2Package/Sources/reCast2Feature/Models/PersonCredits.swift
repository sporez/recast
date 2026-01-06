import Foundation

struct PersonCombinedCredits: Codable, Sendable {
    let cast: [PersonCreditItem]
    let crew: [PersonCreditItem]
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
        case id, title, name, overview, character
        case posterPath = "poster_path"
        case backdropPath = "backdrop_path"
        case voteAverage = "vote_average"
        case releaseDate = "release_date"
        case firstAirDate = "first_air_date"
        case mediaType = "media_type"
    }
}
