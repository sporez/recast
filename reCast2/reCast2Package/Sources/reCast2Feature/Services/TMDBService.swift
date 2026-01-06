import Foundation

enum TMDBEndpoint: Hashable {
    case trendingMovies
    case trendingTV
    case popularMovies
    case popularTV
    case topRatedMovies
    case nowPlayingMovies
    case onTheAirTV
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
    
    var path: String {
        switch self {
        case .trendingMovies: return "/trending/movie/day"
        case .trendingTV: return "/trending/tv/day"
        case .popularMovies: return "/movie/popular"
        case .popularTV: return "/tv/popular"
        case .topRatedMovies: return "/movie/top_rated"
        case .nowPlayingMovies: return "/movie/now_playing"
        case .onTheAirTV: return "/tv/on_the_air"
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
        }
    }
    
    var queryItems: [URLQueryItem] {
        switch self {
        case .search(let query):
            return [URLQueryItem(name: "query", value: query)]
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
    case apiError(String)
    
    var errorDescription: String? {
        switch self {
        case .invalidURL: return "Invalid URL"
        case .invalidResponse: return "Invalid response from server"
        case .decodingError: return "Failed to decode data"
        case .missingApiKey: return "Please enter your TMDB API Key in Settings"
        case .apiError(let reason): return reason
        }
    }
}

actor TMDBService {
    static let shared = TMDBService()
    private let baseURL = "https://api.themoviedb.org/3"
    private let decoder: JSONDecoder
    
    private init() {
        decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .useDefaultKeys // Models already handle keys
    }
    
    func fetch<T: Codable>(_ endpoint: TMDBEndpoint) async throws -> T {
        guard !TMDBConfig.apiKey.isEmpty else {
            throw TMDBError.missingApiKey
        }
        
        var components = URLComponents(string: baseURL + endpoint.path)
        var queryItems = [URLQueryItem(name: "api_key", value: TMDBConfig.apiKey)]
        queryItems.append(contentsOf: endpoint.queryItems)
        components?.queryItems = queryItems
        
        guard let url = components?.url else {
            throw TMDBError.invalidURL
        }
        
        let (data, response) = try await URLSession.shared.data(from: url)
        
        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw TMDBError.invalidResponse
        }
        
        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            print("Decoding error for \(endpoint): \(error)")
            throw TMDBError.decodingError
        }
    }
}
