import Foundation

enum TMDBEndpoint: Hashable, Sendable {
    case trendingMovies
    case trendingTV
    case popularMovies
    case popularTV
    case topRatedMovies
    case topRatedTV
    case nowPlayingMovies
    case upcomingMovies
    case onTheAirTV
    case airingTodayTV
    // Discover endpoints with date filtering
    case discoverMovies(releaseDateGte: String?, releaseDateLte: String?, sortBy: String?, voteCountGte: Int?, popularityGte: Double?)
    case discoverTV(airDateGte: String?, airDateLte: String?, sortBy: String?, voteCountGte: Int?, popularityGte: Double?)
    case movieDetails(Int)
    case tvDetails(Int)
    case tvSeasonDetails(Int, Int) // seriesId, seasonNumber
    case search(String)
    case searchMovies(String)
    case searchTV(String)
    case searchPeople(String)
    case movieGenres
    case tvGenres
    case collection(Int)
    /// Details in English, for filling in an overview the user's language doesn't have
    case movieDetailsInEnglish(Int)
    case tvDetailsInEnglish(Int)
    case similarMovies(Int)
    case similarTV(Int)
    case movieRecommendations(Int)
    case tvRecommendations(Int)
    case watchProviders(id: Int, type: MediaType)
    case personDetails(Int)
    case personCombinedCredits(Int)
    
    // Account Endpoints
    case accountFavoriteMovies(accountId: Int, sessionId: String, oldestFirst: Bool = false)
    case accountFavoriteTV(accountId: Int, sessionId: String, oldestFirst: Bool = false)
    case accountWatchlistMovies(accountId: Int, sessionId: String, oldestFirst: Bool = false)
    case accountWatchlistTV(accountId: Int, sessionId: String, oldestFirst: Bool = false)
    case accountLists(accountId: Int, sessionId: String)
    case v3AddToList(listId: Int, sessionId: String)
    case markFavorite(accountId: Int, sessionId: String)
    case addToWatchlist(accountId: Int, sessionId: String)
    case rateMovie(id: Int, sessionId: String)
    case rateTV(id: Int, sessionId: String)
    case accountStatesMovie(id: Int, sessionId: String)
    case accountStatesTV(id: Int, sessionId: String)
    
    // v4 Lists
    case v4AccountLists(accountId: String, page: Int = 1)
    /// sortBy: TMDB list sort, e.g. "original_order.desc", "title.asc"
    case v4ListDetails(listId: Int, page: Int = 1, sortBy: String? = nil)
    case v3ListDetails(listId: Int)
    case v4Favorites(accountId: Int, page: Int = 1)
    case v4Watchlist(accountId: Int, page: Int = 1)
    case v4UpdateItems(listId: Int)
    case v4RemoveItems(listId: Int)
    case v4ListItemStatus(listId: Int, mediaId: Int, mediaType: String)
    case v4CreateList
    case v4DeleteList(listId: Int)
    case v4UpdateList(listId: Int)
    case configuration
    /// Checks credentials (GET /authentication); used by setup, never cached
    case authentication
    /// Any endpoint at a specific results page; build with `endpoint.page(_:)`
    indirect case paged(TMDBEndpoint, page: Int)

    var path: String {
        switch self {
        case .paged(let base, _): return base.path
        case .trendingMovies: return "/trending/movie/day"
        case .trendingTV: return "/trending/tv/day"
        case .popularMovies: return "/movie/popular"
        case .popularTV: return "/tv/popular"
        case .topRatedMovies: return "/movie/top_rated"
        case .topRatedTV: return "/tv/top_rated"
        case .nowPlayingMovies: return "/movie/now_playing"
        case .upcomingMovies: return "/movie/upcoming"
        case .onTheAirTV: return "/tv/on_the_air"
        case .airingTodayTV: return "/tv/airing_today"
        case .discoverMovies: return "/discover/movie"
        case .discoverTV: return "/discover/tv"
        case .movieDetails(let id): return "/movie/\(id)"
        case .tvDetails(let id): return "/tv/\(id)"
        case .tvSeasonDetails(let id, let season): return "/tv/\(id)/season/\(season)"
        case .search: return "/search/multi"
        case .searchMovies: return "/search/movie"
        case .searchTV: return "/search/tv"
        case .searchPeople: return "/search/person"
        case .movieGenres: return "/genre/movie/list"
        case .collection(let id): return "/collection/\(id)"
        case .movieDetailsInEnglish(let id): return "/movie/\(id)"
        case .tvDetailsInEnglish(let id): return "/tv/\(id)"
        case .tvGenres: return "/genre/tv/list"
        case .similarMovies(let id): return "/movie/\(id)/similar"
        case .similarTV(let id): return "/tv/\(id)/similar"
        case .movieRecommendations(let id): return "/movie/\(id)/recommendations"
        case .tvRecommendations(let id): return "/tv/\(id)/recommendations"
        case .watchProviders(let id, let type): 
            return "/\(type.rawValue)/\(id)/watch/providers"
        case .personDetails(let id): return "/person/\(id)"
        case .personCombinedCredits(let id): return "/person/\(id)/combined_credits"
        case .accountFavoriteMovies(let accountId, _, _): return "/account/\(accountId)/favorite/movies"
        case .accountFavoriteTV(let accountId, _, _): return "/account/\(accountId)/favorite/tv"
        case .accountWatchlistMovies(let accountId, _, _): return "/account/\(accountId)/watchlist/movies"
        case .accountWatchlistTV(let accountId, _, _): return "/account/\(accountId)/watchlist/tv"
        case .accountLists(let accountId, _): return "/account/\(accountId)/lists"
        case .v3AddToList(let listId, _): return "/list/\(listId)/add_item"
        case .markFavorite(let accountId, _): return "/account/\(accountId)/favorite"
        case .addToWatchlist(let accountId, _): return "/account/\(accountId)/watchlist"
        case .rateMovie(let id, _): return "/movie/\(id)/rating"
        case .rateTV(let id, _): return "/tv/\(id)/rating"
        case .accountStatesMovie(let id, _): return "/movie/\(id)/account_states"
        case .accountStatesTV(let id, _): return "/tv/\(id)/account_states"
        case .v4AccountLists(let accountId, _): return "/4/account/\(accountId)/lists"
        case .v4ListDetails(let listId, _, _): return "/4/list/\(listId)"
        case .v3ListDetails(let listId): return "/list/\(listId)"
        case .v4Favorites(let accountId, _): return "/4/account/\(accountId)/movie/favorites"
        case .v4Watchlist(let accountId, _): return "/4/account/\(accountId)/movie/watchlist"
        case .v4UpdateItems(let listId): return "/4/list/\(listId)/items"
        case .v4RemoveItems(let listId): return "/4/list/\(listId)/items"
        case .v4ListItemStatus(let listId, _, _): return "/4/list/\(listId)/item_status"
        case .v4CreateList: return "/4/list"
        case .v4DeleteList(let listId): return "/4/list/\(listId)"
        case .v4UpdateList(let listId): return "/4/list/\(listId)"
        case .configuration: return "/configuration"
        case .authentication: return "/authentication"
        }
    }
    
    var version: TMDBVersion {
        path.hasPrefix("/4/") ? .v4 : .v3
    }

    var queryItems: [URLQueryItem] {
        switch self {
        case .paged(let base, let page):
            return base.queryItems.filter { $0.name != "page" } + [URLQueryItem(name: "page", value: "\(page)")]
        case .search(let query), .searchMovies(let query), .searchTV(let query), .searchPeople(let query):
            return [URLQueryItem(name: "query", value: query)]
        case .movieDetails:
            // Everything a title page shows, in one request
            return [URLQueryItem(name: "append_to_response",
                                 value: "credits,videos,recommendations,similar,watch/providers,release_dates,external_ids")]
        case .tvDetails:
            return [URLQueryItem(name: "append_to_response",
                                 value: "aggregate_credits,videos,recommendations,similar,watch/providers,content_ratings,external_ids")]
        case .discoverMovies(let releaseDateGte, let releaseDateLte, let sortBy, let voteCountGte, let popularityGte):
            var items: [URLQueryItem] = []
            if let gte = releaseDateGte { items.append(URLQueryItem(name: "primary_release_date.gte", value: gte)) }
            if let lte = releaseDateLte { items.append(URLQueryItem(name: "primary_release_date.lte", value: lte)) }
            if let sort = sortBy { items.append(URLQueryItem(name: "sort_by", value: sort)) }
            if let votes = voteCountGte { items.append(URLQueryItem(name: "vote_count.gte", value: "\(votes)")) }
            if let popularity = popularityGte { items.append(URLQueryItem(name: "popularity.gte", value: "\(popularity)")) }
            return items
        case .discoverTV(let airDateGte, let airDateLte, let sortBy, let voteCountGte, let popularityGte):
            var items: [URLQueryItem] = []
            if let gte = airDateGte { items.append(URLQueryItem(name: "air_date.gte", value: gte)) }
            if let lte = airDateLte { items.append(URLQueryItem(name: "air_date.lte", value: lte)) }
            if let sort = sortBy { items.append(URLQueryItem(name: "sort_by", value: sort)) }
            if let votes = voteCountGte { items.append(URLQueryItem(name: "vote_count.gte", value: "\(votes)")) }
            if let popularity = popularityGte { items.append(URLQueryItem(name: "popularity.gte", value: "\(popularity)")) }
            return items
        case .accountFavoriteMovies(_, let sessionId, let oldestFirst),
             .accountFavoriteTV(_, let sessionId, let oldestFirst),
             .accountWatchlistMovies(_, let sessionId, let oldestFirst),
             .accountWatchlistTV(_, let sessionId, let oldestFirst):
            // Newest saved first unless asked otherwise; TMDB defaults to oldest first
            return [URLQueryItem(name: "session_id", value: sessionId),
                    URLQueryItem(name: "sort_by", value: oldestFirst ? "created_at.asc" : "created_at.desc")]
        case .accountLists(_, let sessionId),
             .v3AddToList(_, let sessionId),
             .markFavorite(_, let sessionId),
             .addToWatchlist(_, let sessionId),
             .rateMovie(_, let sessionId),
             .rateTV(_, let sessionId),
             .accountStatesMovie(_, let sessionId),
             .accountStatesTV(_, let sessionId):
            return [URLQueryItem(name: "session_id", value: sessionId)]
        case .v4ListDetails(_, let page, let sortBy):
            return [URLQueryItem(name: "page", value: "\(page)")]
                + (sortBy.map { [URLQueryItem(name: "sort_by", value: $0)] } ?? [])
        case .v4AccountLists(_, let page),
             .v4Favorites(_, let page),
             .v4Watchlist(_, let page):
            return [URLQueryItem(name: "page", value: "\(page)")]
        case .v4UpdateItems, .v4RemoveItems:
            return []
        case .v4ListItemStatus(_, let mediaId, let mediaType):
            return [
                URLQueryItem(name: "media_id", value: "\(mediaId)"),
                URLQueryItem(name: "media_type", value: mediaType)
            ]
        default:
            return []
        }
    }
}

enum TMDBError: Error, LocalizedError, Equatable {
    case invalidURL
    case invalidResponse
    case decodingError
    case missingApiKey
    case v4TokenExpired
    case rateLimited
    case http(status: Int, message: String?)

    var errorDescription: String? {
        switch self {
        case .invalidURL: return "Invalid URL"
        case .invalidResponse: return "Invalid response from server"
        case .decodingError: return "TMDB sent data the app couldn't read."
        case .missingApiKey: return "Enter your TMDB API key in Account (the person icon on Discover)."
        case .v4TokenExpired: return "Your list access has expired. Please re-authorize."
        case .rateLimited: return "TMDB is limiting requests right now. Please try again in a moment."
        case .http(let status, let message):
            switch status {
            case 401: return "TMDB didn't accept your API key. Check your API key and access token in Account (the person icon on Discover)."
            case 404: return message ?? "That item couldn't be found on TMDB."
            case 500...: return "TMDB is having problems right now. Please try again later."
            default: return message ?? "TMDB request failed (HTTP \(status))."
            }
        }
    }
}

enum TMDBVersion {
    case v3
    case v4
}

/// Credentials available for a request. The authorized token carries the user's write
/// access; the read token is the app-level v4 token; the API key is the v3 fallback.
struct TMDBCredentials: Sendable {
    let apiKey: String
    let readToken: String
    let authorizedToken: String?
}

actor TMDBService {
    static let shared = TMDBService()
    private let decoder: JSONDecoder
    private let cache = CacheService.shared

    /// API traffic skips URLCache; responses are cached by CacheService instead.
    static let apiSession: URLSession = {
        let configuration = URLSessionConfiguration.default
        configuration.urlCache = nil
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        configuration.timeoutIntervalForRequest = 20
        return URLSession(configuration: configuration)
    }()

    private static let maxRetries = 2
    /// Mirrors `NetworkStatus.isShowingSavedData` so successful requests only hop to the
    /// main actor when there's a banner to clear
    private var isServingSavedData = false

    private init() {
        decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .useDefaultKeys // Models already handle keys
    }

    /// Fetch data from TMDB API with caching support
    /// - Parameters:
    ///   - endpoint: The TMDB endpoint to fetch from
    ///   - bypassCache: If true, skip cache and fetch fresh data (use for pull-to-refresh)
    func fetch<T: Codable & Sendable>(_ endpoint: TMDBEndpoint, bypassCache: Bool = false) async throws -> T {
        if !bypassCache, let cached: T = await cache.get(endpoint) {
            return cached
        }

        let data: Data
        do {
            data = try await perform(endpoint, method: "GET")
        } catch {
            // Offline or TMDB down: show the last copy we have rather than an error.
            // Pull-to-refresh (bypassCache) still reports the failure.
            if !bypassCache, Self.isUnreachable(error), let stale: T = await cache.get(endpoint, allowExpired: true) {
                Log.network.info("Serving cached \(endpoint.path) after: \(error.localizedDescription)")
                if !isServingSavedData {
                    isServingSavedData = true
                    await NetworkStatus.shared.servedSavedData()
                }
                return stale
            }
            throw error
        }
        let result: T = try decode(data, for: endpoint)
        await cache.set(result, for: endpoint)
        return result
    }

    /// Connectivity failures and server errors, where cached data beats an error screen.
    static func isUnreachable(_ error: Error) -> Bool {
        if case TMDBError.http(let status, _) = error {
            return status >= 500
        }
        guard let urlError = error as? URLError else { return false }
        switch urlError.code {
        case .notConnectedToInternet, .networkConnectionLost, .timedOut, .cannotFindHost,
             .cannotConnectToHost, .dnsLookupFailed, .dataNotAllowed, .internationalRoamingOff:
            return true
        default:
            return false
        }
    }

    func post<T: Codable & Sendable, U: Encodable & Sendable>(endpoint: TMDBEndpoint, body: U) async throws -> T {
        let data = try await perform(endpoint, method: "POST", body: try JSONEncoder().encode(body))
        return try decode(data, for: endpoint)
    }

    func delete<T: Codable & Sendable, U: Encodable & Sendable>(endpoint: TMDBEndpoint, body: U) async throws -> T {
        let data = try await perform(endpoint, method: "DELETE", body: try JSONEncoder().encode(body))
        return try decode(data, for: endpoint)
    }

    func delete<T: Codable & Sendable>(endpoint: TMDBEndpoint) async throws -> T {
        let data = try await perform(endpoint, method: "DELETE")
        return try decode(data, for: endpoint)
    }

    /// Asks TMDB whether these credentials work, without saving them. Throws
    /// `TMDBError.http(401)` when they're rejected.
    func validateCredentials(apiKey: String, readToken: String) async throws {
        let credentials = TMDBCredentials(apiKey: apiKey, readToken: readToken, authorizedToken: nil)
        let (request, _) = try Self.makeRequest(path: TMDBEndpoint.authentication.path, credentials: credentials)
        let (_, response) = try await Self.apiSession.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw TMDBError.invalidResponse }
        guard (200...299).contains(http.statusCode) else {
            throw TMDBError.http(status: http.statusCode, message: nil)
        }
    }

    func put<T: Codable & Sendable, U: Encodable & Sendable>(endpoint: TMDBEndpoint, body: U) async throws -> T {
        let data = try await perform(endpoint, method: "PUT", body: try JSONEncoder().encode(body))
        return try decode(data, for: endpoint)
    }

    // MARK: - Request Pipeline

    private func decode<T: Decodable>(_ data: Data, for endpoint: TMDBEndpoint) throws -> T {
        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            Log.network.error("Decoding \(String(describing: T.self), privacy: .public) failed for \(endpoint.path): \(String(describing: error))")
            throw TMDBError.decodingError
        }
    }

    private func currentCredentials() async -> TMDBCredentials {
        let authorized = await MainActor.run { AuthManager.shared.authorizedV4AccessToken }
        return TMDBCredentials(apiKey: TMDBConfig.apiKey, readToken: TMDBConfig.v4AccessToken, authorizedToken: authorized)
    }

    /// Sends a request and returns the body of a 2xx response. GET requests are retried
    /// with backoff on rate limiting and server errors.
    private func perform(_ endpoint: TMDBEndpoint, method: String, body: Data? = nil) async throws -> Data {
        let credentials = await currentCredentials()
        var preferApiKey = false
        var attempt = 0
        while true {
            let (request, usedAuthorizedToken) = try Self.makeRequest(
                path: endpoint.path, queryItems: endpoint.queryItems + endpoint.localeQueryItems, method: method, body: body,
                credentials: credentials, preferApiKey: preferApiKey
            )
            let (data, response) = try await Self.apiSession.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                throw TMDBError.invalidResponse
            }
            if (200...299).contains(http.statusCode) {
                if isServingSavedData {
                    isServingSavedData = false
                    await NetworkStatus.shared.requestSucceeded()
                }
                return data
            }

            let message = (try? decoder.decode(StatusResponse.self, from: data))?.statusMessage
            Log.network.error("HTTP \(http.statusCode) for \(method, privacy: .public) \(endpoint.path): \(message ?? "no message")")

            // Only the authorized token expiring should drop write access, not a bad read token
            if http.statusCode == 401 && endpoint.version == .v4 && usedAuthorizedToken {
                await MainActor.run {
                    AuthManager.shared.clearV4Credentials()
                }
                throw TMDBError.v4TokenExpired
            }

            // A mistyped or revoked read token shouldn't break v3 calls when a valid API key is set
            if http.statusCode == 401 && endpoint.version == .v3 && !preferApiKey
                && !credentials.readToken.isEmpty && !credentials.apiKey.isEmpty {
                preferApiKey = true
                continue
            }

            let isRetryable = http.statusCode == 429 || http.statusCode >= 500
            if method == "GET" && isRetryable && attempt < Self.maxRetries {
                attempt += 1
                try await Task.sleep(for: Self.retryDelay(for: http, attempt: attempt))
                continue
            }

            if http.statusCode == 429 {
                throw TMDBError.rateLimited
            }
            throw TMDBError.http(status: http.statusCode, message: message)
        }
    }

    static func retryDelay(for response: HTTPURLResponse, attempt: Int) -> Duration {
        if let header = response.value(forHTTPHeaderField: "Retry-After"), let seconds = Double(header) {
            return .milliseconds(Int(min(seconds, 5) * 1000))
        }
        return .milliseconds(500 * (1 << (attempt - 1)))
    }

    /// Builds an authenticated TMDB request. Credentials go in the Authorization header
    /// whenever a token is available; the v3 API key is only put in the URL as a fallback.
    /// - Returns: The request, and whether the user's authorized v4 token was used.
    static func makeRequest(
        path: String,
        queryItems: [URLQueryItem] = [],
        method: String = "GET",
        body: Data? = nil,
        credentials: TMDBCredentials,
        preferApiKey: Bool = false
    ) throws -> (URLRequest, usedAuthorizedToken: Bool) {
        let version: TMDBVersion = path.hasPrefix("/4/") ? .v4 : .v3
        var allQueryItems = queryItems
        var bearer: String?
        var usedAuthorizedToken = false

        switch version {
        case .v4:
            // User-specific v4 endpoints need the authorized token
            if let authorized = credentials.authorizedToken, !authorized.isEmpty {
                bearer = authorized
                usedAuthorizedToken = true
            } else if !credentials.readToken.isEmpty {
                bearer = credentials.readToken
            }
        case .v3:
            if !credentials.readToken.isEmpty && !(preferApiKey && !credentials.apiKey.isEmpty) {
                bearer = credentials.readToken
            } else if !credentials.apiKey.isEmpty {
                allQueryItems.insert(URLQueryItem(name: "api_key", value: credentials.apiKey), at: 0)
            }
        }

        guard bearer != nil || allQueryItems.contains(where: { $0.name == "api_key" }) else {
            throw TMDBError.missingApiKey
        }

        var components = URLComponents(string: TMDBConfig.apiBaseURL)
        components?.path = version == .v4 ? path : "/3" + path
        components?.queryItems = allQueryItems.isEmpty ? nil : allQueryItems
        // URLComponents leaves '+' unescaped and TMDB reads it as a space ("c++" -> "c  ")
        let encodedQuery = components?.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B")
        components?.percentEncodedQuery = encodedQuery
        guard let url = components?.url else {
            throw TMDBError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if let bearer {
            request.setValue("Bearer \(bearer)", forHTTPHeaderField: "Authorization")
        }
        if let body {
            request.httpBody = body
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        return (request, usedAuthorizedToken)
    }

    // MARK: - Cache Management

    /// Invalidate cache for a specific endpoint
    func invalidateCache(for endpoint: TMDBEndpoint) async {
        await cache.invalidate(endpoint)
    }

    /// Invalidate all cached user-specific data (favorites, watchlists, lists)
    func invalidateUserCache() async {
        await cache.invalidate(scope: .user)
    }

    /// Invalidate all discover lists (use after settings change or manual refresh)
    func invalidateDiscoverCache() async {
        await cache.invalidate(scope: .discover)
    }

    /// Clear all cached data
    func clearAllCache() async {
        await cache.invalidateAll()
    }
    
    /// Fetches the API configuration (specifically for images)
    func fetchConfiguration() async {
        do {
            let config: TMDBConfiguration = try await fetch(.configuration)
            // Store the secure base URL
            // We append the size placeholder logic implicitly in TMDBConfig, 
            // but the API returns something like "https://image.tmdb.org/t/p/"
            // We verify it has a trailing slash or add it if missing.
            var url = config.images.secureBaseUrl
            if !url.hasSuffix("/") {
                url += "/"
            }
            
            await MainActor.run {
                TMDBConfig.dynamicImageBaseURL = url
            }
        } catch {
            Log.network.error("Failed to fetch TMDB configuration: \(error.localizedDescription)")
        }
    }
}

// MARK: - API Models

public struct AccountStates: Codable, Sendable {
    public let id: Int
    public let favorite: Bool
    public let rated: RatedStatus
    public let watchlist: Bool
    
    public enum RatedStatus: Codable, Sendable {
        case unrated
        case rated(value: Double)
        
        public init(from decoder: Decoder) throws {
            let container = try decoder.singleValueContainer()
            if let boolValue = try? container.decode(Bool.self), boolValue == false {
                self = .unrated
            } else if let objectValue = try? container.decode(RatedValue.self) {
                self = .rated(value: objectValue.value)
            } else {
                self = .unrated
            }
        }
        
        public func encode(to encoder: Encoder) throws {
            var container = encoder.singleValueContainer()
            switch self {
            case .unrated:
                try container.encode(false)
            case .rated(let value):
                try container.encode(RatedValue(value: value))
            }
        }
        
        private struct RatedValue: Codable {
            let value: Double
        }
    }
}

public struct RatingRequestBody: Codable, Sendable {
    public let value: Double
    
    public init(value: Double) {
        self.value = value
    }
}

public struct StatusResponse: Codable, Sendable {
    public let statusCode: Int
    public let statusMessage: String
    
    enum CodingKeys: String, CodingKey {
        case statusCode = "status_code"
        case statusMessage = "status_message"
    }
}

// v3 POST Requests
public struct V3ListItemRequest: Codable, Sendable {
    public let mediaId: Int
    
    enum CodingKeys: String, CodingKey {
        case mediaId = "media_id"
    }
    
    public init(mediaId: Int) {
        self.mediaId = mediaId
    }
}

public struct FavoriteRequest: Codable, Sendable {
    public let mediaType: String
    public let mediaId: Int
    public let favorite: Bool
    
    enum CodingKeys: String, CodingKey {
        case mediaType = "media_type"
        case mediaId = "media_id"
        case favorite
    }
}

public struct WatchlistRequest: Codable, Sendable {
    public let mediaType: String
    public let mediaId: Int
    public let watchlist: Bool
    
    enum CodingKeys: String, CodingKey {
        case mediaType = "media_type"
        case mediaId = "media_id"
        case watchlist
    }
}

// v4 POST Requests
public struct V4UpdateItemsRequest: Codable, Sendable {
    public let items: [V4ListItemRequest]
    
    public init(items: [V4ListItemRequest]) {
        self.items = items
    }
}

public struct V4ListItemRequest: Codable, Sendable {
    public let mediaType: String
    public let mediaId: Int

    enum CodingKeys: String, CodingKey {
        case mediaType = "media_type"
        case mediaId = "media_id"
    }

    public init(mediaType: String, mediaId: Int) {
        self.mediaType = mediaType
        self.mediaId = mediaId
    }
}

public struct ListItemStatusResponse: Codable, Sendable {
    public let id: Int
    public let mediaId: Int
    public let mediaType: String
    public let success: Bool

    enum CodingKeys: String, CodingKey {
        case id
        case mediaId = "media_id"
        case mediaType = "media_type"
        case success
    }
}

public struct CreateListRequest: Codable, Sendable {
    public let name: String
    public let description: String
    public let iso639_1: String
    public let isPublic: Bool

    enum CodingKeys: String, CodingKey {
        case name, description
        case iso639_1 = "iso_639_1"
        case isPublic = "public"
    }

    public init(name: String, description: String = "", language: String = "en", isPublic: Bool = false) {
        self.name = name
        self.description = description
        self.iso639_1 = language
        self.isPublic = isPublic
    }
}

/// Renames a v4 list (PUT /4/list/{id}).
public struct UpdateListRequest: Codable, Sendable {
    public let name: String
    public let description: String?

    public init(name: String, description: String? = nil) {
        self.name = name
        self.description = description
    }
}

public struct CreateListResponse: Codable, Sendable {
    public let success: Bool
    public let statusCode: Int
    public let statusMessage: String
    public let id: Int?

    enum CodingKeys: String, CodingKey {
        case success
        case statusCode = "status_code"
        case statusMessage = "status_message"
        case id
    }
}

// v3 List Models
public struct V3ListDetail: Codable, Sendable {
    public let id: String
    public let name: String
    public let items: [TMDBListItem]
    public let itemCount: Int
    
    enum CodingKeys: String, CodingKey {
        case id, name, items
        case itemCount = "item_count"
    }
    
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        // Handle ID as either String or Int
        if let stringId = try? container.decode(String.self, forKey: .id) {
            self.id = stringId
        } else if let intId = try? container.decode(Int.self, forKey: .id) {
            self.id = String(intId)
        } else {
            self.id = ""
        }
        self.name = try container.decode(String.self, forKey: .name)
        self.items = try container.decodeIfPresent(LossyArray<TMDBListItem>.self, forKey: .items)?.elements ?? []
        self.itemCount = try container.decode(Int.self, forKey: .itemCount)
    }
}
