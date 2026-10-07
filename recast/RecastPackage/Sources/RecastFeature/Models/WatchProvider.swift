import Foundation

struct WatchProviderResponse: Codable, Sendable {
    /// Absent when the providers come appended to a details response
    let id: Int?
    let results: [String: WatchProviderResult]
}

struct WatchProviderResult: Codable, Sendable {
    let link: String?
    let flatrate: [WatchProvider]?
    let rent: [WatchProvider]?
    let buy: [WatchProvider]?
    let ads: [WatchProvider]?
    let free: [WatchProvider]?
}

struct WatchProvider: Codable, Identifiable, Hashable, Sendable {
    let providerId: Int
    let providerName: String
    let logoPath: String?
    let displayPriority: Int
    
    var id: Int { providerId }
    
    enum CodingKeys: String, CodingKey {
        case providerId = "provider_id"
        case providerName = "provider_name"
        case logoPath = "logo_path"
        case displayPriority = "display_priority"
    }
}
