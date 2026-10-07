import Foundation
import Testing
@testable import RecastFeature

@MainActor
@Suite("Recent history")
struct RecentHistoryStoreTests {
    private func isolatedDefaults() throws -> UserDefaults {
        let name = "RecentHistoryStoreTests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    private func movie(_ id: Int) -> RecentItem {
        RecentItem(kind: .movie, itemID: id, title: "Movie \(id)", imagePath: nil)
    }

    @Test("Viewing again moves the item to the front instead of duplicating it")
    func viewedIsDeduplicatedNewestFirst() throws {
        let store = RecentHistoryStore(defaults: try isolatedDefaults())
        store.recordView(movie(1))
        store.recordView(movie(2))
        store.recordView(movie(1))
        #expect(store.viewed.map(\.itemID) == [1, 2])
    }

    @Test("A movie and a TV show with the same id are separate entries")
    func kindsAreDistinct() throws {
        let store = RecentHistoryStore(defaults: try isolatedDefaults())
        store.recordView(movie(1))
        store.recordView(RecentItem(kind: .tv, itemID: 1, title: "Show", imagePath: nil))
        #expect(store.viewed.count == 2)
    }

    @Test func viewedIsCapped() throws {
        let store = RecentHistoryStore(defaults: try isolatedDefaults())
        for id in 1...(RecentHistoryStore.maxViewed + 5) {
            store.recordView(movie(id))
        }
        #expect(store.viewed.count == RecentHistoryStore.maxViewed)
        #expect(store.viewed.first?.itemID == RecentHistoryStore.maxViewed + 5)
    }

    @Test func searchesIgnoreCaseAndBlankQueries() throws {
        let store = RecentHistoryStore(defaults: try isolatedDefaults())
        store.recordSearch("Dune")
        store.recordSearch("  ")
        store.recordSearch("fargo")
        store.recordSearch(" dune ")
        #expect(store.searches == ["dune", "fargo"])
    }

    @Test func historySurvivesRelaunch() throws {
        let defaults = try isolatedDefaults()
        let store = RecentHistoryStore(defaults: defaults)
        store.recordView(movie(7))
        store.recordSearch("Thor")
        let reloaded = RecentHistoryStore(defaults: defaults)
        #expect(reloaded.viewed.map(\.itemID) == [7])
        #expect(reloaded.searches == ["Thor"])
    }

    @Test func clearing() throws {
        let store = RecentHistoryStore(defaults: try isolatedDefaults())
        store.recordView(movie(1))
        store.recordSearch("Dune")
        store.clearViewed()
        store.clearSearches()
        #expect(store.viewed.isEmpty)
        #expect(store.searches.isEmpty)
    }

    @Test("Unreadable saved data starts empty instead of failing")
    func corruptDataStartsEmpty() throws {
        let defaults = try isolatedDefaults()
        defaults.set(Data("not json".utf8), forKey: RecentHistoryStore.viewedKey)
        #expect(RecentHistoryStore(defaults: defaults).viewed.isEmpty)
    }
}
