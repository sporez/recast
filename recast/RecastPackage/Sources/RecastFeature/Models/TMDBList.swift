import Foundation

public struct TMDBList: Codable, Identifiable, Sendable, Equatable, Hashable {
    public let id: Int
    public let name: String
    public let description: String
    public let posterPath: String?
    public let backdropPath: String?
    public let itemCount: Int
    public let averageRating: Double?
    public let runtime: Int?
    public let isPublic: Bool
    /// v4 lists only, e.g. "2026-10-06 14:02:11 UTC"
    public let updatedAt: String?
    
    enum CodingKeys: String, CodingKey {
        case id, name, description, runtime
        case posterPath = "poster_path"
        case backdropPath = "backdrop_path"
        case itemCount = "item_count"
        case averageRating = "average_rating"
        case isPublic = "public"
        case updatedAt = "updated_at"
    }

    // Separate key for v4 API which uses different field name
    private enum V4CodingKeys: String, CodingKey {
        case numberOfItems = "number_of_items"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        // Handle ID as either String or Int
        if let intId = try? container.decode(Int.self, forKey: .id) {
            self.id = intId
        } else if let stringId = try? container.decode(String.self, forKey: .id), let intId = Int(stringId) {
            self.id = intId
        } else {
            throw DecodingError.dataCorruptedError(forKey: .id, in: container,
                                                   debugDescription: "List id is not an integer")
        }
        
        self.name = try container.decode(String.self, forKey: .name)
        self.description = (try? container.decode(String.self, forKey: .description)) ?? ""
        self.posterPath = try? container.decode(String.self, forKey: .posterPath)
        self.backdropPath = try? container.decode(String.self, forKey: .backdropPath)
        // v3 API uses "item_count", v4 API uses "number_of_items"
        let v4Container = try decoder.container(keyedBy: V4CodingKeys.self)
        self.itemCount = (try? container.decode(Int.self, forKey: .itemCount))
            ?? (try? v4Container.decode(Int.self, forKey: .numberOfItems))
            ?? 0
        self.averageRating = try? container.decode(Double.self, forKey: .averageRating)
        self.runtime = try? container.decode(Int.self, forKey: .runtime)
        self.isPublic = (try? container.decode(Bool.self, forKey: .isPublic)) ?? true
        self.updatedAt = try? container.decode(String.self, forKey: .updatedAt)
    }

    // Initializer for manual creation (like fallback from v3)
    public init(id: Int, name: String, description: String, posterPath: String?, backdropPath: String?, itemCount: Int,
                averageRating: Double?, runtime: Int?, isPublic: Bool, updatedAt: String? = nil) {
        self.id = id
        self.name = name
        self.description = description
        self.posterPath = posterPath
        self.backdropPath = backdropPath
        self.itemCount = itemCount
        self.averageRating = averageRating
        self.runtime = runtime
        self.isPublic = isPublic
        self.updatedAt = updatedAt
    }
}

public enum ListType: Identifiable, Equatable, Hashable, Sendable {
    case favorites
    case watchlist
    case custom(TMDBList)

    public var id: String {
        switch self {
        case .favorites: return "favorites"
        case .watchlist: return "watchlist"
        case .custom(let list): return String(list.id)
        }
    }

    public var title: String {
        switch self {
        case .favorites: return "Favorites"
        case .watchlist: return "Watch Later"
        case .custom(let list): return list.name
        }
    }

    public var isCustom: Bool {
        if case .custom = self { return true }
        return false
    }
}

public struct TMDBListResponse: Codable, Sendable {
    public let page: Int
    public let results: [TMDBList]
    public let totalPages: Int
    public let totalResults: Int
    
    enum CodingKeys: String, CodingKey {
        case page, results
        case totalPages = "total_pages"
        case totalResults = "total_results"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        page = try container.decodeIfPresent(Int.self, forKey: .page) ?? 1
        results = try container.decodeIfPresent(LossyArray<TMDBList>.self, forKey: .results)?.elements ?? []
        totalPages = try container.decodeIfPresent(Int.self, forKey: .totalPages) ?? 1
        totalResults = try container.decodeIfPresent(Int.self, forKey: .totalResults) ?? results.count
    }
}

public struct TMDBListItem: Codable, Identifiable, Sendable {
    public let id: Int
    public let mediaType: String?
    public let title: String? // Movie
    public let name: String? // TV
    public let posterPath: String?
    public let backdropPath: String?
    public let voteAverage: Double?
    public let overview: String?
    public let releaseDate: String? // Movie
    public let firstAirDate: String? // TV
    
    enum CodingKeys: String, CodingKey {
        case id, title, name, overview
        case mediaType = "media_type"
        case posterPath = "poster_path"
        case backdropPath = "backdrop_path"
        case voteAverage = "vote_average"
        case releaseDate = "release_date"
        case firstAirDate = "first_air_date"
    }
    
    public var titleOrName: String {
        title ?? name ?? "Unknown"
    }
    
    public var mediaTypeOrDefault: String {
        mediaType ?? "movie"
    }
    
    public init(id: Int, mediaType: String?, title: String?, name: String?, posterPath: String?, backdropPath: String?, voteAverage: Double?, overview: String?, releaseDate: String?, firstAirDate: String?) {
        self.id = id
        self.mediaType = mediaType
        self.title = title
        self.name = name
        self.posterPath = posterPath
        self.backdropPath = backdropPath
        self.voteAverage = voteAverage
        self.overview = overview
        self.releaseDate = releaseDate
        self.firstAirDate = firstAirDate
    }
    
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        // Handle ID as either String or Int
        if let intId = try? container.decode(Int.self, forKey: .id) {
            self.id = intId
        } else if let stringId = try? container.decode(String.self, forKey: .id), let intId = Int(stringId) {
            self.id = intId
        } else {
            throw DecodingError.dataCorruptedError(forKey: .id, in: container,
                                                   debugDescription: "List item id is not an integer")
        }
        self.mediaType = try? container.decode(String.self, forKey: .mediaType)
        self.title = try? container.decode(String.self, forKey: .title)
        self.name = try? container.decode(String.self, forKey: .name)
        self.overview = try? container.decode(String.self, forKey: .overview)
        self.posterPath = try? container.decode(String.self, forKey: .posterPath)
        self.backdropPath = try? container.decode(String.self, forKey: .backdropPath)
        self.voteAverage = try? container.decode(Double.self, forKey: .voteAverage)
        self.releaseDate = try? container.decode(String.self, forKey: .releaseDate)
        self.firstAirDate = try? container.decode(String.self, forKey: .firstAirDate)
    }
}

public struct TMDBListDetail: Codable, Sendable {
    public let id: Int
    public let name: String
    public let results: [TMDBListItem]
    public let totalPages: Int
    public let totalResults: Int
    
    enum CodingKeys: String, CodingKey {
        case id, name, results
        case totalPages = "total_pages"
        case totalResults = "total_results"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if let intId = try? container.decode(Int.self, forKey: .id) {
            self.id = intId
        } else if let stringId = try? container.decode(String.self, forKey: .id), let intId = Int(stringId) {
            self.id = intId
        } else {
            self.id = 0
        }
        self.name = try container.decode(String.self, forKey: .name)
        self.results = try container.decodeIfPresent(LossyArray<TMDBListItem>.self, forKey: .results)?.elements ?? []
        self.totalPages = (try? container.decode(Int.self, forKey: .totalPages)) ?? 1
        self.totalResults = (try? container.decode(Int.self, forKey: .totalResults)) ?? 0
    }
}
