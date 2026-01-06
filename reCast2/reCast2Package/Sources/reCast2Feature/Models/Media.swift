import Foundation

enum MediaType: String, Codable {
    case movie
    case tv
    case person
}

struct TMDBResponse<T: Codable>: Codable, @unchecked Sendable {
    let page: Int
    let results: [T]
    let totalPages: Int
    let totalResults: Int
    
    enum CodingKeys: String, CodingKey {
        case page, results
        case totalPages = "total_pages"
        case totalResults = "total_results"
    }
}

// Common fields often used in lists
protocol MediaItem: Identifiable, Codable {
    var id: Int { get }
    var titleOrName: String { get }
    var posterPath: String? { get }
    var backdropPath: String? { get }
    var voteAverage: Double { get }
    var overview: String { get }
    var releaseDateOrFirstAirDate: String? { get }
}
