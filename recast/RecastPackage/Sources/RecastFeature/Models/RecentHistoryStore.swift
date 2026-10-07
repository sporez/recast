import Foundation
import Observation

/// A title or person the user opened, for the Search screen's Recently Viewed row.
struct RecentItem: Codable, Hashable, Identifiable, Sendable {
    enum Kind: String, Codable, Sendable {
        case movie, tv, person
    }

    let kind: Kind
    let itemID: Int
    let title: String
    /// Poster for titles, profile photo for people
    let imagePath: String?

    var id: String { "\(kind.rawValue)-\(itemID)" }

    var destination: MediaDestination {
        switch kind {
        case .movie: .movie(itemID, preview: MediaPreview(title: title, posterPath: imagePath))
        case .tv: .tv(itemID, preview: MediaPreview(title: title, posterPath: imagePath))
        case .person: .person(itemID)
        }
    }
}

/// Recently viewed titles and people, and recent search queries. Saved on change.
@MainActor
@Observable
final class RecentHistoryStore {
    static let shared = RecentHistoryStore()

    static let maxViewed = 20
    static let maxSearches = 10
    static let viewedKey = "recent_viewed_v1"
    static let searchesKey = "recent_searches_v1"

    private(set) var viewed: [RecentItem]
    private(set) var searches: [String]

    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        viewed = Self.load([RecentItem].self, key: Self.viewedKey, from: defaults) ?? []
        searches = Self.load([String].self, key: Self.searchesKey, from: defaults) ?? []
    }

    /// Moves the item to the front, keeping the newest `maxViewed`.
    func recordView(_ item: RecentItem) {
        viewed.removeAll { $0.id == item.id }
        viewed.insert(item, at: 0)
        viewed = Array(viewed.prefix(Self.maxViewed))
        save(viewed, key: Self.viewedKey)
    }

    /// Moves the query to the front (ignoring case and surrounding spaces), keeping the newest `maxSearches`.
    func recordSearch(_ query: String) {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        searches.removeAll { $0.caseInsensitiveCompare(trimmed) == .orderedSame }
        searches.insert(trimmed, at: 0)
        searches = Array(searches.prefix(Self.maxSearches))
        save(searches, key: Self.searchesKey)
    }

    func clearSearches() {
        searches = []
        save(searches, key: Self.searchesKey)
    }

    func clearViewed() {
        viewed = []
        save(viewed, key: Self.viewedKey)
    }

    private func save<T: Encodable>(_ value: T, key: String) {
        do {
            defaults.set(try JSONEncoder().encode(value), forKey: key)
        } catch {
            Log.settings.error("Failed to save \(key, privacy: .public): \(error.localizedDescription)")
        }
    }

    private static func load<T: Decodable>(_ type: T.Type, key: String, from defaults: UserDefaults) -> T? {
        guard let data = defaults.data(forKey: key) else { return nil }
        do {
            return try JSONDecoder().decode(type, from: data)
        } catch {
            Log.settings.error("Failed to read \(key, privacy: .public): \(error.localizedDescription)")
            return nil
        }
    }
}
