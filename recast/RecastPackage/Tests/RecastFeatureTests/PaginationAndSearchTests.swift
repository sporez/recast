import Foundation
import Synchronization
import Testing
@testable import RecastFeature

private func splitPage(_ endpoint: TMDBEndpoint) -> (TMDBEndpoint, Int) {
    if case .paged(let base, let page) = endpoint { return (base, page) }
    return (endpoint, 1)
}

private struct Row: Identifiable {
    let id: Int
}

@MainActor
@Suite("PagedResults")
struct PagedResultsTests {
    @Test func appendsPagesDeduplicatesAndStopsAtLastPage() async {
        let results = PagedResults<Row> { page in
            // Page 2 repeats id 2 from page 1, as shifting popularity feeds do
            .init(items: page == 1 ? [Row(id: 1), Row(id: 2)] : [Row(id: 2), Row(id: 3)], totalPages: 2)
        }

        await results.loadFirstPageIfNeeded()
        await results.loadNextPage()
        await results.loadNextPage()

        #expect(results.items.map(\.id) == [1, 2, 3])
        #expect(results.currentPage == 2)
        #expect(!results.canLoadMore)
    }

    @Test func errorIsShownAndRetryContinues() async {
        let shouldFail = Mutex(true)
        let results = PagedResults<Row> { page in
            if page == 2 && shouldFail.withLock({ $0 }) { throw StubError() }
            return .init(items: [Row(id: page)], totalPages: 3)
        }

        await results.loadNextPage()
        await results.loadNextPage()
        #expect(results.errorMessage == "stub failure")
        #expect(results.items.count == 1)

        shouldFail.withLock { $0 = false }
        await results.loadNextPage()
        #expect(results.errorMessage == nil)
        #expect(results.items.map(\.id) == [1, 2])
    }

    @Test func emptyFeedHasNoMorePages() async {
        let results = PagedResults<Row> { _ in .init(items: [], totalPages: 0) }
        await results.loadNextPage()
        #expect(results.hasLoaded)
        #expect(!results.canLoadMore)
    }

    @Test func categoryFeedRequestsPagedEndpoint() async throws {
        let client = StubTMDBClient { _, _ in JSON.page([JSON.movie(1), JSON.movie(2, poster: nil)], page: 2, totalPages: 9) }
        let page = try await CategoryFeed.fetchPage(2, of: .popularMovies, client: client)

        #expect(page.items.map(\.id) == [1])
        #expect(page.totalPages == 9)
        #expect(client.calls.first?.endpoint == .popularMovies.page(2))
        #expect(client.calls.first?.endpoint.queryItems.contains(URLQueryItem(name: "page", value: "2")) == true)
    }
}

@MainActor
@Suite("SearchViewModel")
struct SearchViewModelTests {
    private func makeClient() -> StubTMDBClient {
        StubTMDBClient { _, endpoint in
            let (base, page) = splitPage(endpoint)
            guard case .search(let query) = base else {
                return JSON.page([])
            }
            if query == "fail" { throw StubError() }
            return JSON.page([#"{"media_type": "movie", "id": \#(page * 10), "title": "\#(query) \#(page)", "poster_path": "/p.jpg"}"#,
                              #"{"media_type": "person", "id": 99, "name": "Someone"}"#],
                             page: page, totalPages: 2)
        }
    }

    @Test func searchShowsMoviesAndPeople() async {
        let viewModel = SearchViewModel(client: makeClient(), debounce: .zero)
        viewModel.query = "  dune "
        await viewModel.searchCurrentQuery()

        #expect(viewModel.activeQuery == "dune")
        #expect(viewModel.results.items.map(\.id) == ["m-10", "p-99"])
        #expect(viewModel.results.canLoadMore)

        await viewModel.results.loadNextPage()
        // The same person on page 2 isn't repeated
        #expect(viewModel.results.items.map(\.id) == ["m-10", "p-99", "m-20"])
    }

    @Test func newQueryReplacesResults() async {
        let viewModel = SearchViewModel(client: makeClient(), debounce: .zero)
        viewModel.query = "alien"
        await viewModel.searchCurrentQuery()
        viewModel.query = "heat"
        await viewModel.searchCurrentQuery()

        guard case .movie(let movie) = viewModel.results.items.first else {
            Issue.record("Expected a movie result")
            return
        }
        #expect(movie.title == "heat 1")
        #expect(viewModel.results.items.map(\.id) == ["m-10", "p-99"])
    }

    @Test func failedSearchSurfacesError() async {
        let viewModel = SearchViewModel(client: makeClient(), debounce: .zero)
        viewModel.query = "fail"
        await viewModel.searchCurrentQuery()
        #expect(viewModel.results.errorMessage == "stub failure")
        #expect(!viewModel.isAwaitingResults)
    }

    @Test("Each scope uses its own TMDB search", arguments: [
        (SearchScope.all, TMDBEndpoint.search("dune")),
        (SearchScope.movies, TMDBEndpoint.searchMovies("dune")),
        (SearchScope.tv, TMDBEndpoint.searchTV("dune")),
        (SearchScope.people, TMDBEndpoint.searchPeople("dune")),
    ])
    func scopeEndpoint(scope: SearchScope, endpoint: TMDBEndpoint) async {
        let client = StubTMDBClient { _, _ in JSON.page([]) }
        let viewModel = SearchViewModel(client: client, debounce: .zero)
        viewModel.scope = scope
        viewModel.query = "dune"
        await viewModel.searchCurrentQuery()
        #expect(client.calls.map(\.endpoint) == [endpoint])
    }

    @Test("Changing scope keeps the query and replaces the results")
    func changingScopeReplacesResults() async {
        let client = StubTMDBClient { _, endpoint in
            switch splitPage(endpoint).0 {
            case .searchPeople: JSON.page([#"{"id": 3, "name": "Florence Pugh"}"#])
            default: JSON.page([#"{"media_type": "movie", "id": 1, "title": "Midsommar"}"#])
            }
        }
        let viewModel = SearchViewModel(client: client, debounce: .zero)
        viewModel.query = "pugh"
        await viewModel.searchCurrentQuery()
        #expect(viewModel.results.items.map(\.id) == ["m-1"])

        viewModel.scope = .people
        #expect(viewModel.isAwaitingResults)
        await viewModel.searchCurrentQuery()
        #expect(viewModel.activeQuery == "pugh")
        #expect(viewModel.activeScope == .people)
        #expect(viewModel.results.items.map(\.id) == ["p-3"])
    }

    private func isolatedHistory() throws -> RecentHistoryStore {
        let name = "SearchHistory-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defaults.removePersistentDomain(forName: name)
        return RecentHistoryStore(defaults: defaults)
    }

    @Test("Opening a result records the search; typing alone doesn't")
    func openingResultRecordsSearch() async throws {
        let history = try isolatedHistory()
        let viewModel = SearchViewModel(client: makeClient(), debounce: .zero, history: history)
        viewModel.query = "dun"
        await viewModel.searchCurrentQuery()
        viewModel.query = "dune"
        await viewModel.searchCurrentQuery()
        #expect(history.searches.isEmpty)

        viewModel.recordCurrentSearch()
        #expect(history.searches == ["dune"])
    }

    @Test("A result opened while a newer query is still being typed isn't recorded under it")
    func staleResultsAreNotRecorded() async throws {
        let history = try isolatedHistory()
        let viewModel = SearchViewModel(client: makeClient(), debounce: .zero, history: history)
        viewModel.query = "dune"
        await viewModel.searchCurrentQuery()
        viewModel.query = "dune part"
        viewModel.recordCurrentSearch()
        #expect(history.searches.isEmpty)
    }

    @Test func pressingSearchRecordsTheTypedQuery() throws {
        let history = try isolatedHistory()
        let viewModel = SearchViewModel(client: makeClient(), debounce: .zero, history: history)
        viewModel.query = "  fargo "
        viewModel.recordSubmittedSearch()
        #expect(history.searches == ["fargo"])
    }

    @Test func clearingQueryClearsResults() async {
        let viewModel = SearchViewModel(client: makeClient(), debounce: .zero)
        viewModel.query = "dune"
        await viewModel.searchCurrentQuery()
        viewModel.query = ""
        await viewModel.searchCurrentQuery()
        #expect(viewModel.results.items.isEmpty)
        #expect(viewModel.activeQuery.isEmpty)
    }

    @Test func cancelledSearchDoesNotRun() async {
        let client = makeClient()
        let viewModel = SearchViewModel(client: client, debounce: .seconds(5))
        viewModel.query = "dune"
        let task = Task { await viewModel.searchCurrentQuery() }
        task.cancel()
        await task.value
        #expect(client.calls.isEmpty)
    }
}

@MainActor
@Suite("Search suggestions")
struct SearchSuggestionTests {
    @Test("A suggestion row with the same name as a Discover row shows the same list")
    func upcomingMoviesMatchesDiscover() throws {
        let settings = DiscoverSettings.defaultSettings()
        let viewModel = SearchViewModel(client: StubTMDBClient { _, _ in JSON.page([]) }, loadSettings: { settings })
        let discoverTitles = Set(DiscoverListDefinition.allLists.map(\.title))

        for option in viewModel.suggestionOptions() where discoverTitles.contains(option.title) {
            let definition = try #require(DiscoverListDefinition.allLists.first { $0.title == option.title })
            #expect(option.endpoint == definition.endpoint(using: settings), "\(option.title)")
        }
    }
}

@Suite("Search results")
struct SearchResultTests {
    static let multiSearch = #"""
    {"page": 1, "total_pages": 1, "total_results": 3, "results": [
        {"media_type": "movie", "id": 1, "title": "Midsommar", "poster_path": "/m.jpg", "vote_average": 7.1},
        {"media_type": "movie", "id": 2, "title": "A Festival Short", "poster_path": null, "vote_average": 0},
        {"media_type": "person", "id": 3, "name": "Florence Pugh", "profile_path": "/f.jpg",
         "known_for_department": "Acting",
         "known_for": [{"media_type": "movie", "id": 1, "title": "Midsommar"}, {"media_type": "tv", "id": 9, "name": "The Little Drummer Girl"}]},
        {"media_type": "movie", "id": 4, "title": "", "poster_path": "/x.jpg"}
    ]}
    """#

    @Test("People and poster-less titles are kept; untitled results are not")
    func peopleAndPosterlessTitlesAreKept() throws {
        let response = try JSONDecoder().decode(TMDBResponse<SearchResult>.self, from: Data(Self.multiSearch.utf8))
        let items = response.results.compactMap(SearchItem.init)
        #expect(items.map(\.id) == ["m-1", "m-2", "p-3"])
        guard case .person(let person) = items[2] else {
            Issue.record("Expected a person")
            return
        }
        #expect(person.knownForDepartment == "Acting")
        #expect(person.knownFor.compactMap(\.titleOrName) == ["Midsommar", "The Little Drummer Girl"])
    }

    @Test("Search results with people still round-trip through the cache")
    func personResultsEncodeForCache() throws {
        let response = try JSONDecoder().decode(TMDBResponse<SearchResult>.self, from: Data(Self.multiSearch.utf8))
        let reencoded = try JSONEncoder().encode(response)
        let decoded = try JSONDecoder().decode(TMDBResponse<SearchResult>.self, from: reencoded)
        #expect(decoded.results.compactMap(SearchItem.init).map(\.id) == ["m-1", "m-2", "p-3"])
    }
}
