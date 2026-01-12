import Foundation

enum TMDBEndpoint: Hashable {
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
    case movieCredits(Int)
    case tvCredits(Int)
    case tvAggregateCredits(Int)
    case tvExternalIds(Int)
    case movieVideos(Int)
    case tvVideos(Int)
    case similarMovies(Int)
    case similarTV(Int)
    case movieRecommendations(Int)
    case tvRecommendations(Int)
    case watchProviders(id: Int, type: MediaType)
    case personDetails(Int)
    case personCombinedCredits(Int)
    
    // Account Endpoints
    case accountFavoriteMovies(accountId: Int, sessionId: String)
    case accountFavoriteTV(accountId: Int, sessionId: String)
    case accountWatchlistMovies(accountId: Int, sessionId: String)
    case accountWatchlistTV(accountId: Int, sessionId: String)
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
    case v4ListDetails(listId: Int, page: Int = 1)
    case v3ListDetails(listId: Int)
    case v4Favorites(accountId: Int, page: Int = 1)
    case v4Watchlist(accountId: Int, page: Int = 1)
    case v4UpdateItems(listId: Int)
    case v4RemoveItems(listId: Int)
    case v4ListItemStatus(listId: Int, mediaId: Int, mediaType: String)
    case v4CreateList
    case v4DeleteList(listId: Int)
    case configuration

    var path: String {
        switch self {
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
        case .movieCredits(let id): return "/movie/\(id)/credits"
        case .tvCredits(let id): return "/tv/\(id)/credits"
        case .tvAggregateCredits(let id): return "/tv/\(id)/aggregate_credits"
        case .tvExternalIds(let id): return "/tv/\(id)/external_ids"
        case .movieVideos(let id): return "/movie/\(id)/videos"
        case .tvVideos(let id): return "/tv/\(id)/videos"
        case .similarMovies(let id): return "/movie/\(id)/similar"
        case .similarTV(let id): return "/tv/\(id)/similar"
        case .movieRecommendations(let id): return "/movie/\(id)/recommendations"
        case .tvRecommendations(let id): return "/tv/\(id)/recommendations"
        case .watchProviders(let id, let type): 
            return "/\(type.rawValue)/\(id)/watch/providers"
        case .personDetails(let id): return "/person/\(id)"
        case .personCombinedCredits(let id): return "/person/\(id)/combined_credits"
        case .accountFavoriteMovies(let accountId, _): return "/account/\(accountId)/favorite/movies"
        case .accountFavoriteTV(let accountId, _): return "/account/\(accountId)/favorite/tv"
        case .accountWatchlistMovies(let accountId, _): return "/account/\(accountId)/watchlist/movies"
        case .accountWatchlistTV(let accountId, _): return "/account/\(accountId)/watchlist/tv"
        case .accountLists(let accountId, _): return "/account/\(accountId)/lists"
        case .v3AddToList(let listId, _): return "/list/\(listId)/add_item"
        case .markFavorite(let accountId, _): return "/account/\(accountId)/favorite"
        case .addToWatchlist(let accountId, _): return "/account/\(accountId)/watchlist"
        case .rateMovie(let id, _): return "/movie/\(id)/rating"
        case .rateTV(let id, _): return "/tv/\(id)/rating"
        case .accountStatesMovie(let id, _): return "/movie/\(id)/account_states"
        case .accountStatesTV(let id, _): return "/tv/\(id)/account_states"
        case .v4AccountLists(let accountId, _): return "/4/account/\(accountId)/lists"
        case .v4ListDetails(let listId, _): return "/4/list/\(listId)"
        case .v3ListDetails(let listId): return "/list/\(listId)"
        case .v4Favorites(let accountId, _): return "/4/account/\(accountId)/movie/favorites"
        case .v4Watchlist(let accountId, _): return "/4/account/\(accountId)/movie/watchlist"
        case .v4UpdateItems(let listId): return "/4/list/\(listId)/items"
        case .v4RemoveItems(let listId): return "/4/list/\(listId)/items"
        case .v4ListItemStatus(let listId, _, _): return "/4/list/\(listId)/item_status"
        case .v4CreateList: return "/4/list"
        case .v4DeleteList(let listId): return "/4/list/\(listId)"
        case .configuration: return "/configuration"
        }
    }
    
    var queryItems: [URLQueryItem] {
        switch self {
        case .search(let query):
            return [URLQueryItem(name: "query", value: query)]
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
        case .accountFavoriteMovies(_, let sessionId),
             .accountFavoriteTV(_, let sessionId),
             .accountWatchlistMovies(_, let sessionId),
             .accountWatchlistTV(_, let sessionId),
             .accountLists(_, let sessionId),
             .v3AddToList(_, let sessionId),
             .markFavorite(_, let sessionId),
             .addToWatchlist(_, let sessionId),
             .rateMovie(_, let sessionId),
             .rateTV(_, let sessionId),
             .accountStatesMovie(_, let sessionId),
             .accountStatesTV(_, let sessionId):
            return [URLQueryItem(name: "session_id", value: sessionId)]
        case .v4AccountLists(_, let page),
             .v4ListDetails(_, let page),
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

enum TMDBError: Error, LocalizedError {
    case invalidURL
    case invalidResponse
    case decodingError
    case missingApiKey
    case v4TokenExpired
    case apiError(String)

    var errorDescription: String? {
        switch self {
        case .invalidURL: return "Invalid URL"
        case .invalidResponse: return "Invalid response from server"
        case .decodingError: return "Failed to decode data"
        case .missingApiKey: return "Please enter your TMDB API Key in Settings"
        case .v4TokenExpired: return "Your list access has expired. Please re-authorize."
        case .apiError(let reason): return reason
        }
    }
}

enum TMDBVersion {
    case v3
    case v4
}

actor TMDBService {
    static let shared = TMDBService()
    private let officialTMDBURL = "https://api.themoviedb.org"
    private let decoder: JSONDecoder
    private let cache = CacheService.shared

    private init() {
        decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .useDefaultKeys // Models already handle keys
    }

    /// Returns the appropriate base URL - v4 auth endpoints must use official TMDB API
    private func baseURL(for endpoint: TMDBEndpoint) -> String {
        // v4 endpoints require authorization and must go directly to TMDB
        if endpoint.path.hasPrefix("/4/") {
            return officialTMDBURL
        }
        return TMDBConfig.apiBaseURL
    }

    /// Fetch data from TMDB API with caching support
    /// - Parameters:
    ///   - endpoint: The TMDB endpoint to fetch from
    ///   - bypassCache: If true, skip cache and fetch fresh data (use for pull-to-refresh)
    func fetch<T: Codable & Sendable>(_ endpoint: TMDBEndpoint, bypassCache: Bool = false) async throws -> T {
        guard !TMDBConfig.apiKey.isEmpty else {
            throw TMDBError.missingApiKey
        }

        // Check cache first (unless bypassed)
        if !bypassCache {
            let cacheStart = Date()
            if let cached: T = await cache.get(endpoint) {
                let cacheTime = Date().timeIntervalSince(cacheStart)
                print("✅ Cache HIT for \(endpoint.path) in \(Int(cacheTime * 1000))ms")
                return cached
            }
            let cacheTime = Date().timeIntervalSince(cacheStart)
            print("❌ Cache MISS for \(endpoint.path) (checked in \(Int(cacheTime * 1000))ms)")
        }

        let version = endpoint.path.hasPrefix("/4/") ? TMDBVersion.v4 : TMDBVersion.v3
        let path = version == .v4 ? endpoint.path : "/3" + endpoint.path

        var components = URLComponents(string: baseURL(for: endpoint) + path)
        var queryItems: [URLQueryItem] = []
        if version == .v3 {
            queryItems.append(URLQueryItem(name: "api_key", value: TMDBConfig.apiKey))
        }
        queryItems.append(contentsOf: endpoint.queryItems)
        components?.queryItems = queryItems.isEmpty ? nil : queryItems
        
        guard let url = components?.url else {
            throw TMDBError.invalidURL
        }
        
        var request = URLRequest(url: url)
        // Use authorized v4 token if available, otherwise fall back to read-only token
        let v4Token = await MainActor.run { AuthManager.shared.authorizedV4AccessToken } ?? TMDBConfig.v4AccessToken
        if !v4Token.isEmpty {
            request.addValue("Bearer \(v4Token)", forHTTPHeaderField: "Authorization")
        }

        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw TMDBError.invalidResponse
        }
        
        if !(200...299).contains(httpResponse.statusCode) {
            if let str = String(data: data, encoding: .utf8) {
                 print("API Error (\(httpResponse.statusCode)) for \(endpoint): \(str)")
            }
            // If 401 on v4 endpoint, the v4 token has expired
            if httpResponse.statusCode == 401 && version == .v4 {
                await MainActor.run {
                    AuthManager.shared.clearV4Credentials()
                }
                throw TMDBError.v4TokenExpired
            }
            throw TMDBError.invalidResponse
        }

        do {
            let result = try decoder.decode(T.self, from: data)
            // Store in cache for future requests
            await cache.set(result, for: endpoint)
            return result
        } catch {
            print("Decoding error for \(endpoint): \(error)")
            throw TMDBError.decodingError
        }
    }

    func post<T: Codable, U: Encodable>(endpoint: TMDBEndpoint, body: U) async throws -> T {
        guard !TMDBConfig.apiKey.isEmpty else {
            throw TMDBError.missingApiKey
        }
        
        let version = endpoint.path.hasPrefix("/4/") ? TMDBVersion.v4 : TMDBVersion.v3
        let path = version == .v4 ? endpoint.path : "/3" + endpoint.path

        var components = URLComponents(string: baseURL(for: endpoint) + path)
        var queryItems: [URLQueryItem] = []
        if version == .v3 {
            queryItems.append(URLQueryItem(name: "api_key", value: TMDBConfig.apiKey))
        }
        queryItems.append(contentsOf: endpoint.queryItems)
        components?.queryItems = queryItems.isEmpty ? nil : queryItems
        
        guard let url = components?.url else {
            throw TMDBError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        // Use authorized v4 token if available, otherwise fall back to read-only token
        let v4Token = await MainActor.run { AuthManager.shared.authorizedV4AccessToken } ?? TMDBConfig.v4AccessToken
        if !v4Token.isEmpty {
            request.addValue("Bearer \(v4Token)", forHTTPHeaderField: "Authorization")
        }
        let bodyData = try JSONEncoder().encode(body)
        request.httpBody = bodyData
        
        if let bodyString = String(data: bodyData, encoding: .utf8) {
            print("TMDBService: POST to \(url.absoluteString) with body: \(bodyString)")
        }
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw TMDBError.invalidResponse
        }

        if !(200...299).contains(httpResponse.statusCode) {
            if let str = String(data: data, encoding: .utf8) {
                 print("API Error Response (\(httpResponse.statusCode)): \(str)")
                 // Try to decode status response for better error
                 if let status = try? decoder.decode(StatusResponse.self, from: data) {
                     throw TMDBError.apiError(status.statusMessage)
                 }
            }
            throw TMDBError.invalidResponse
        }
        
        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            print("Decoding error for \(endpoint): \(error)")
            throw TMDBError.decodingError
        }
    }
    
    func delete<T: Codable, U: Encodable>(endpoint: TMDBEndpoint, body: U) async throws -> T {
        guard !TMDBConfig.apiKey.isEmpty else {
            throw TMDBError.missingApiKey
        }

        let version = endpoint.path.hasPrefix("/4/") ? TMDBVersion.v4 : TMDBVersion.v3
        let path = version == .v4 ? endpoint.path : "/3" + endpoint.path

        var components = URLComponents(string: baseURL(for: endpoint) + path)
        var queryItems: [URLQueryItem] = []
        if version == .v3 {
            queryItems.append(URLQueryItem(name: "api_key", value: TMDBConfig.apiKey))
        }
        queryItems.append(contentsOf: endpoint.queryItems)
        components?.queryItems = queryItems.isEmpty ? nil : queryItems

        guard let url = components?.url else {
            throw TMDBError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "DELETE"
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        let v4Token = await MainActor.run { AuthManager.shared.authorizedV4AccessToken } ?? TMDBConfig.v4AccessToken
        if !v4Token.isEmpty {
            request.addValue("Bearer \(v4Token)", forHTTPHeaderField: "Authorization")
        }
        request.httpBody = try JSONEncoder().encode(body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw TMDBError.invalidResponse
        }

        if !(200...299).contains(httpResponse.statusCode) {
            if let str = String(data: data, encoding: .utf8) {
                print("API Error Response (\(httpResponse.statusCode)): \(str)")
                if let status = try? decoder.decode(StatusResponse.self, from: data) {
                    throw TMDBError.apiError(status.statusMessage)
                }
            }
            throw TMDBError.invalidResponse
        }

        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            print("Decoding error for \(endpoint): \(error)")
            throw TMDBError.decodingError
        }
    }

    func delete<T: Codable>(endpoint: TMDBEndpoint) async throws -> T {
        guard !TMDBConfig.apiKey.isEmpty else {
            throw TMDBError.missingApiKey
        }
        
        let version = endpoint.path.hasPrefix("/4/") ? TMDBVersion.v4 : TMDBVersion.v3
        let path = version == .v4 ? endpoint.path : "/3" + endpoint.path

        var components = URLComponents(string: baseURL(for: endpoint) + path)
        var queryItems: [URLQueryItem] = []
        if version == .v3 {
            queryItems.append(URLQueryItem(name: "api_key", value: TMDBConfig.apiKey))
        }
        queryItems.append(contentsOf: endpoint.queryItems)
        components?.queryItems = queryItems.isEmpty ? nil : queryItems
        
        guard let url = components?.url else {
            throw TMDBError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "DELETE"
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        // Use authorized v4 token if available, otherwise fall back to read-only token
        let v4Token = await MainActor.run { AuthManager.shared.authorizedV4AccessToken } ?? TMDBConfig.v4AccessToken
        if !v4Token.isEmpty {
            request.addValue("Bearer \(v4Token)", forHTTPHeaderField: "Authorization")
        }

        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw TMDBError.invalidResponse
        }

        if !(200...299).contains(httpResponse.statusCode) {
            if let str = String(data: data, encoding: .utf8) {
                 print("API Error Response (\(httpResponse.statusCode)): \(str)")
                 // Try to decode status response for better error
                 if let status = try? decoder.decode(StatusResponse.self, from: data) {
                     throw TMDBError.apiError(status.statusMessage)
                 }
            }
            throw TMDBError.invalidResponse
        }
        
        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            print("Decoding error for \(endpoint): \(error)")
            throw TMDBError.decodingError
        }
    }

    // MARK: - Cache Management

    /// Invalidate cache for a specific endpoint
    func invalidateCache(for endpoint: TMDBEndpoint) async {
        await cache.invalidate(endpoint)
    }

    /// Invalidate all cached user-specific data (favorites, watchlists, lists)
    func invalidateUserCache() async {
        await cache.invalidatePattern("account")
        await cache.invalidatePattern("v4/account")
        await cache.invalidatePattern("/4/list")
        await cache.invalidatePattern("/list/")
    }

    /// Invalidate all discover lists (use after settings change or manual refresh)
    func invalidateDiscoverCache() async {
        await cache.invalidatePattern("trending")
        await cache.invalidatePattern("popular")
        await cache.invalidatePattern("discover")
        await cache.invalidatePattern("now_playing")
        await cache.invalidatePattern("upcoming")
        await cache.invalidatePattern("on_the_air")
        await cache.invalidatePattern("airing_today")
        await cache.invalidatePattern("top_rated")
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
            print("✅ TMDB Configuration Fetched. Image Base URL: \(url)")
        } catch {
            print("⚠️ Failed to fetch TMDB configuration: \(error)")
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

public struct RatingRequestBody: Codable {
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
public struct V3ListItemRequest: Codable {
    public let mediaId: Int
    
    enum CodingKeys: String, CodingKey {
        case mediaId = "media_id"
    }
    
    public init(mediaId: Int) {
        self.mediaId = mediaId
    }
}

public struct FavoriteRequest: Codable {
    public let mediaType: String
    public let mediaId: Int
    public let favorite: Bool
    
    enum CodingKeys: String, CodingKey {
        case mediaType = "media_type"
        case mediaId = "media_id"
        case favorite
    }
}

public struct WatchlistRequest: Codable {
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
public struct V4UpdateItemsRequest: Codable {
    public let items: [V4ListItemRequest]
    
    public init(items: [V4ListItemRequest]) {
        self.items = items
    }
}

public struct V4ListItemRequest: Codable {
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

public struct CreateListRequest: Codable {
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
public struct V3ListResponse: Codable, Sendable {
    public let page: Int
    public let results: [V3List]
    public let totalPages: Int
    public let totalResults: Int
    
    enum CodingKeys: String, CodingKey {
        case page, results
        case totalPages = "total_pages"
        case totalResults = "total_results"
    }
}

public struct V3List: Codable, Identifiable, Sendable {
    public let id: Int
    public let name: String
    public let description: String?
    public let posterPath: String?
    public let itemCount: Int
    public let listType: String
    
    enum CodingKeys: String, CodingKey {
        case id, name, description
        case posterPath = "poster_path"
        case itemCount = "item_count"
        case listType = "list_type"
    }
}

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
        self.items = try container.decode([TMDBListItem].self, forKey: .items)
        self.itemCount = try container.decode(Int.self, forKey: .itemCount)
    }
}
