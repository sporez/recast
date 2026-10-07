import Foundation
import Testing
@testable import RecastFeature

@Suite("CacheService")
struct CacheServiceTests {
    let directory = FileManager.default.temporaryDirectory
        .appendingPathComponent("CacheServiceTests-\(UUID().uuidString)", isDirectory: true)

    private func makeCache() -> CacheService {
        CacheService(directory: directory, configuration: CacheConfiguration())
    }

    private let sample = TMDBResponse(page: 1, results: [Movie.sample(id: 1)], totalPages: 1, totalResults: 1)

    @Test func keyExcludesCredentials() {
        let key = CacheService.cacheKey(for: .accountFavoriteMovies(accountId: 5, sessionId: "secret-session"))
        #expect(!key.contains("secret-session"))
        #expect(!key.contains("session_id"))
        #expect(key == "/account/5/favorite/movies?sort_by=created_at.desc")
    }

    @Test func fileNameIsFixedLengthForLongKeys() {
        let longQuery = String(repeating: "a very long search query ", count: 40)
        let name = CacheService.fileName(forKey: CacheService.cacheKey(for: .search(longQuery)))
        #expect(name.count == 64)
    }

    @Test func roundTripsThroughMemoryAndDisk() async {
        await makeCache().set(sample, for: .trendingMovies)

        // A fresh instance has an empty memory cache, so this must come from disk
        let cached: TMDBResponse<Movie>? = await makeCache().get(.trendingMovies)
        #expect(cached?.results.first?.id == 1)
    }

    @Test func invalidatingUserScopeKeepsOtherScopes() async {
        let cache = makeCache()
        let favorites = TMDBEndpoint.accountFavoriteMovies(accountId: 1, sessionId: "s")
        await cache.set(sample, for: favorites)
        await cache.set(sample, for: .trendingMovies)

        await cache.invalidate(scope: .user)

        let user: TMDBResponse<Movie>? = await cache.get(favorites)
        let discover: TMDBResponse<Movie>? = await cache.get(.trendingMovies)
        #expect(user == nil)
        #expect(discover != nil)

        // Also gone from disk, not just memory
        let fromDisk: TMDBResponse<Movie>? = await makeCache().get(favorites)
        #expect(fromDisk == nil)
    }

    @Test func actionEndpointsAreNeverCached() async {
        let cache = makeCache()
        let endpoint = TMDBEndpoint.accountStatesMovie(id: 1, sessionId: "s")
        await cache.set(sample, for: endpoint)
        let cached: TMDBResponse<Movie>? = await cache.get(endpoint)
        #expect(cached == nil)
    }

    @Test func endpointsMapToExpectedScopes() {
        #expect(TMDBEndpoint.v4ListDetails(listId: 1).cacheScope == .user)
        #expect(TMDBEndpoint.v3ListDetails(listId: 1).cacheScope == .user)
        #expect(TMDBEndpoint.popularTV.cacheScope == .discover)
        #expect(TMDBEndpoint.movieDetails(1).cacheScope == .content)
    }
}

extension Movie {
    static func sample(id: Int, title: String = "Sample") -> Movie {
        try! JSONDecoder().decode(Movie.self, from: Data(#"{"id": \#(id), "title": "\#(title)"}"#.utf8))
    }
}

@Suite("CacheService offline fallback")
struct CacheServiceFallbackTests {
    @Test func expiredEntriesAreOnlyReturnedWhenAllowed() async throws {
        var configuration = CacheConfiguration()
        configuration.trendingTTL = 0.01
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("CacheFallback-\(UUID().uuidString)", isDirectory: true)
        let cache = CacheService(directory: directory, configuration: configuration)
        let sample = TMDBResponse(page: 1, results: [Movie.sample(id: 9)], totalPages: 1, totalResults: 1)

        await cache.set(sample, for: .trendingMovies)
        try await Task.sleep(for: .milliseconds(50))

        let fresh: TMDBResponse<Movie>? = await cache.get(.trendingMovies)
        let stale: TMDBResponse<Movie>? = await cache.get(.trendingMovies, allowExpired: true)
        #expect(fresh == nil)
        #expect(stale?.results.first?.id == 9)

        // Also from disk in a new instance
        let fromDisk: TMDBResponse<Movie>? = await CacheService(directory: directory, configuration: configuration)
            .get(.trendingMovies, allowExpired: true)
        #expect(fromDisk?.results.first?.id == 9)
    }

    @Test func onlyConnectivityAndServerErrorsFallBack() {
        #expect(TMDBService.isUnreachable(URLError(.notConnectedToInternet)))
        #expect(TMDBService.isUnreachable(TMDBError.http(status: 503, message: nil)))
        #expect(!TMDBService.isUnreachable(TMDBError.http(status: 401, message: nil)))
        #expect(!TMDBService.isUnreachable(URLError(.cancelled)))
        #expect(!TMDBService.isUnreachable(TMDBError.decodingError))
    }
}

@MainActor
@Suite("Offline status")
struct NetworkStatusTests {
    @Test("Serving saved data shows the banner; the next request that gets through clears it")
    func savedDataThenSuccess() {
        let status = NetworkStatus()
        #expect(!status.isShowingSavedData)
        status.servedSavedData()
        #expect(status.isShowingSavedData)
        status.requestSucceeded()
        #expect(!status.isShowingSavedData)
    }

    @Test("Only connectivity failures and server errors fall back to saved data")
    func unreachableErrors() {
        #expect(TMDBService.isUnreachable(URLError(.notConnectedToInternet)))
        #expect(TMDBService.isUnreachable(TMDBError.http(status: 503, message: nil)))
        #expect(!TMDBService.isUnreachable(TMDBError.http(status: 401, message: nil)))
        #expect(!TMDBService.isUnreachable(URLError(.cancelled)))
    }
}
