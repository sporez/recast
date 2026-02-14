import Foundation

public struct TMDBConfiguration: Codable, Sendable {
    public let images: TMDBImagesConfiguration
}

public struct TMDBImagesConfiguration: Codable, Sendable {
    public let secureBaseUrl: String
    public let baseUrl: String
    public let posterSizes: [String]
    public let backdropSizes: [String]
    
    enum CodingKeys: String, CodingKey {
        case secureBaseUrl = "secure_base_url"
        case baseUrl = "base_url"
        case posterSizes = "poster_sizes"
        case backdropSizes = "backdrop_sizes"
    }
}
