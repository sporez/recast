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

/// Where a title can be watched in one region, for the inline strip on title pages.
struct WatchSummary: Equatable, Sendable {
    /// Subscription, free and ad-supported services
    let stream: [WatchProvider]
    /// Rent or buy, excluding services already listed under stream
    let rentOrBuy: [WatchProvider]

    var isEmpty: Bool { stream.isEmpty && rentOrBuy.isEmpty }

    init(result: WatchProviderResult?) {
        func merged(_ lists: [[WatchProvider]?], excluding excluded: Set<Int> = []) -> [WatchProvider] {
            var seen = excluded
            return lists.compactMap { $0 }.joined()
                .sorted { $0.displayPriority < $1.displayPriority }
                .filter { seen.insert($0.providerId).inserted }
        }
        stream = merged([result?.flatrate, result?.free, result?.ads])
        rentOrBuy = merged([result?.rent, result?.buy], excluding: Set(stream.map(\.providerId)))
    }
}
