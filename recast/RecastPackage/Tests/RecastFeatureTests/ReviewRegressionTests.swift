import Foundation
import Testing
@testable import RecastFeature

@Suite("Review regressions")
struct ReviewRegressionTests {
    @Test func searchResultsSurviveACacheRoundTrip() throws {
        let json = """
        {"page": 1, "total_pages": 1, "total_results": 2, "results": [
          {"media_type": "movie", "id": 1, "title": "Film", "poster_path": "/a.jpg"},
          {"media_type": "tv", "id": 2, "name": "Series", "poster_path": "/b.jpg"}
        ]}
        """
        let original = try JSONDecoder().decode(TMDBResponse<SearchResult>.self, from: Data(json.utf8))
        let cached = try JSONDecoder().decode(TMDBResponse<SearchResult>.self, from: JSONEncoder().encode(original))

        #expect(cached.results.count == 2)
        #expect(cached.results[0].movie?.title == "Film")
        #expect(cached.results[1].tv?.name == "Series")
    }

    @Test func plusSignsInQueriesAreEscaped() throws {
        let (request, _) = try TMDBService.makeRequest(
            path: "/search/multi", queryItems: [URLQueryItem(name: "query", value: "c++ & more")],
            credentials: TMDBCredentials(apiKey: "", readToken: "READ", authorizedToken: nil))
        let query = try #require(request.url?.query)
        #expect(query.contains("c%2B%2B"))
        #expect(!query.contains("+"))
        #expect(URLComponents(url: request.url!, resolvingAgainstBaseURL: false)?.queryItems?.first?.value == "c++ & more")
    }

    @Test func v3CanFallBackToApiKey() throws {
        let credentials = TMDBCredentials(apiKey: "KEY", readToken: "READ", authorizedToken: nil)
        let (request, _) = try TMDBService.makeRequest(path: "/movie/1", credentials: credentials, preferApiKey: true)
        #expect(request.value(forHTTPHeaderField: "Authorization") == nil)
        #expect(request.url?.query?.contains("api_key=KEY") == true)
    }
}

private struct Row: Identifiable {
    let id: Int
}

@MainActor
@Suite("Pagination regressions")
struct PaginationRegressionTests {
    @Test func pagesWithNothingNewAreSkipped() async {
        // Page 2 only repeats page 1; the loader should continue to page 3 instead of stalling
        let results = PagedResults<Row> { page in
            .init(items: page == 3 ? [Row(id: 3)] : [Row(id: 1)], totalPages: 5)
        }
        await results.loadNextPage()
        await results.loadNextPage()

        #expect(results.items.map(\.id) == [1, 3])
        #expect(results.currentPage == 3)
    }

    @Test func emptyPagesStopAtTheEnd() async {
        let results = PagedResults<Row> { _ in .init(items: [], totalPages: 3) }
        await results.loadNextPage()
        #expect(results.currentPage == 3)
        #expect(!results.canLoadMore)
    }
}
