import Foundation
import Testing
@testable import RecastFeature

@Suite("List sorting and filtering")
struct ListSortingTests {
    @Test("Custom list sorts map to TMDB's v4 sort values and reach the request")
    func customListSort() {
        #expect(ListSortOrder.newestAdded.v4SortBy == "original_order.desc")
        #expect(ListSortOrder.title.v4SortBy == "title.asc")
        let endpoint = TMDBEndpoint.v4ListDetails(listId: 8, sortBy: ListSortOrder.rating.v4SortBy).page(2)
        #expect(endpoint.queryItems.contains(URLQueryItem(name: "sort_by", value: "vote_average.desc")))
        #expect(endpoint.queryItems.contains(URLQueryItem(name: "page", value: "2")))
    }

    @Test("Watchlist and Favorites sort by when items were saved")
    func accountListSort() {
        let newest = TMDBEndpoint.accountWatchlistMovies(accountId: 1, sessionId: "s")
        let oldest = TMDBEndpoint.accountWatchlistMovies(accountId: 1, sessionId: "s", oldestFirst: true)
        #expect(newest.queryItems.contains(URLQueryItem(name: "sort_by", value: "created_at.desc")))
        #expect(oldest.queryItems.contains(URLQueryItem(name: "sort_by", value: "created_at.asc")))
        #expect(ListSortOrder.accountListOptions == [.newestAdded, .oldestAdded])
    }

    @Test func filter() {
        let movie = TMDBListItem(id: 1, mediaType: "movie", title: "M", name: nil, posterPath: nil, backdropPath: nil,
                                 voteAverage: nil, overview: nil, releaseDate: nil, firstAirDate: nil)
        let show = TMDBListItem(id: 2, mediaType: "tv", title: nil, name: "S", posterPath: nil, backdropPath: nil,
                                voteAverage: nil, overview: nil, releaseDate: nil, firstAirDate: nil)
        #expect([movie, show].filter(ListFilter.movies.includes).map(\.id) == [1])
        #expect([movie, show].filter(ListFilter.tv.includes).map(\.id) == [2])
        #expect([movie, show].filter(ListFilter.all.includes).count == 2)
    }
}

@Suite("Removing from lists")
struct ListRemovalTests {
    let session = AccountSession(sessionId: "s", accountId: 1, v4AccountId: "abc")
    let item = TMDBListItem(id: 284053, mediaType: "movie", title: "Thor: Ragnarok", name: nil, posterPath: nil,
                            backdropPath: nil, voteAverage: nil, overview: nil, releaseDate: nil, firstAirDate: nil)

    @Test("Each list type uses its own TMDB call, then clears cached lists")
    func removeEndpoints() async throws {
        let client = StubTMDBClient { _, _ in JSON.ok }
        try await ListEditing.remove(item, from: .watchlist, session: session, client: client)
        try await ListEditing.remove(item, from: .favorites, session: session, client: client)
        try await ListEditing.remove(item, from: .custom(listID: 8), session: session, client: client)
        #expect(client.calls("POST") == [.addToWatchlist(accountId: 1, sessionId: "s"), .markFavorite(accountId: 1, sessionId: "s")])
        #expect(client.calls("DELETE") == [.v4RemoveItems(listId: 8)])
        #expect(client.invalidations == 3)
    }

    @MainActor
    @Test func pagedResultsDropRemovedItems() async {
        let results = PagedResults<TMDBListItem>(key: { AnyHashable($0.listKey) }) { _ in
            .init(items: [self.item], totalPages: 1)
        }
        await results.loadNextPage()
        results.remove { $0.id == 284053 }
        #expect(results.items.isEmpty)
    }
}

@Suite("Watchlist and Favorites feed")
struct AccountListFeedTests {
    @Test("All interleaves movies and shows, and pages until both run out")
    func allInterleaves() async throws {
        let client = StubTMDBClient { _, endpoint in
            var base = endpoint
            var page = 1
            if case .paged(let inner, let number) = endpoint { base = inner; page = number }
            switch base {
            case .accountWatchlistMovies:
                return #"{"page": \#(page), "total_pages": 3, "total_results": 5, "results": [\#(JSON.movie(page * 10))]}"#
            case .accountWatchlistTV:
                return #"{"page": \#(page), "total_pages": 1, "total_results": 1, "results": \#(page == 1 ? "[\(JSON.show(1))]" : "[]")}"#
            default:
                throw StubError()
            }
        }
        let first = try await AccountListFeed.fetchPage(1, listType: .watchlist, filter: .all, oldestFirst: false,
                                                        accountId: 1, sessionId: "s", client: client)
        #expect(first.items.map(\.listKey) == ["movie-10", "tv-1"])
        #expect(first.totalPages == 3)
        let second = try await AccountListFeed.fetchPage(2, listType: .watchlist, filter: .all, oldestFirst: false,
                                                         accountId: 1, sessionId: "s", client: client)
        #expect(second.items.map(\.listKey) == ["movie-20"])
    }

    @Test func singleKind() async throws {
        let client = StubTMDBClient { _, _ in JSON.page([JSON.show(4)]) }
        let page = try await AccountListFeed.fetchPage(1, listType: .favorites, filter: .tv, oldestFirst: true,
                                                       accountId: 1, sessionId: "s", client: client)
        #expect(page.items.map(\.listKey) == ["tv-4"])
        #expect(client.calls.first?.endpoint == .accountFavoriteTV(accountId: 1, sessionId: "s", oldestFirst: true))
    }
}

@Suite("Quick save")
struct QuickSaveTests {
    @Test("Poster menu saves only add, then clear cached lists")
    func addOnly() async throws {
        let client = StubTMDBClient { _, _ in JSON.ok }
        let session = AccountSession(sessionId: "s", accountId: 1, v4AccountId: nil)
        try await ListEditing.add(id: 5, type: .tv, to: .watchlist, session: session, client: client)
        try await ListEditing.add(id: 5, type: .tv, to: .favorites, session: session, client: client)
        #expect(client.calls("POST") == [.addToWatchlist(accountId: 1, sessionId: "s"), .markFavorite(accountId: 1, sessionId: "s")])
        #expect(client.invalidations == 2)
    }
}
