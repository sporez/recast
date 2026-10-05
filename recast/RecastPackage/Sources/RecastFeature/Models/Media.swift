import Foundation

enum MediaType: String, Codable, Sendable {
    case movie
    case tv
    case person
    case mixed  // For combined lists (favorites, watchlist, custom lists with both movies and TV)
}

struct TMDBResponse<T: Codable>: Codable {
    let page: Int
    let results: [T]
    let totalPages: Int
    let totalResults: Int
    
    enum CodingKeys: String, CodingKey {
        case page, results
        case totalPages = "total_pages"
        case totalResults = "total_results"
    }

    init(page: Int, results: [T], totalPages: Int, totalResults: Int) {
        self.page = page
        self.results = results
        self.totalPages = totalPages
        self.totalResults = totalResults
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        page = try container.decodeIfPresent(Int.self, forKey: .page) ?? 1
        // One malformed item shouldn't blank out the whole list
        results = try container.decodeIfPresent(LossyArray<T>.self, forKey: .results)?.elements ?? []
        totalPages = try container.decodeIfPresent(Int.self, forKey: .totalPages) ?? 1
        totalResults = try container.decodeIfPresent(Int.self, forKey: .totalResults) ?? results.count
    }
}

extension TMDBResponse: Sendable where T: Sendable {}

/// Decodes an array, skipping elements that fail to decode instead of failing the whole array.
struct LossyArray<Element: Decodable>: Decodable {
    let elements: [Element]

    init(from decoder: Decoder) throws {
        var container = try decoder.unkeyedContainer()
        var elements: [Element] = []
        while !container.isAtEnd {
            if let element = try? container.decode(Element.self) {
                elements.append(element)
            } else {
                // Advance past the bad element
                _ = try? container.decode(SkippedElement.self)
            }
        }
        self.elements = elements
    }

    private struct SkippedElement: Decodable {}
}

// Common fields often used in lists
protocol MediaItem: Identifiable, Codable, Sendable {
    var id: Int { get }
    var titleOrName: String { get }
    var posterPath: String? { get }
    var backdropPath: String? { get }
    var voteAverage: Double { get }
    var overview: String { get }
    var releaseDateOrFirstAirDate: String? { get }
}
