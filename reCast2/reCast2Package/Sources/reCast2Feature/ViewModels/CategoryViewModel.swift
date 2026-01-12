import Foundation
import SwiftUI
import Combine

@MainActor
class CategoryViewModel: ObservableObject {
    @Published var items: [MediaItemWrapper] = [] // Wrapper to handle both Movie and TV
    @Published var isLoading = false
    @Published var error: String?
    
    private let endpoint: TMDBEndpoint
    
    init(endpoint: TMDBEndpoint) {
        self.endpoint = endpoint
    }
    
    func load() async {
        guard items.isEmpty else { return } // Don't reload if we have data
        isLoading = true
        
        do {
            // We need to know if the endpoint returns Movies or TV to decode correctly
            // This is a bit tricky with generic endpoints.
            // Simplified approach: Try decoding as Movie, then TV.
            
            // Note: In a real app, we'd pass the type explicitly.
            // Let's deduce based on endpoint path or pass a type enum.
            
            // Hack for now: Fetch as generic media if possible or try both.
            // Better: switch on endpoint.
            
            switch endpoint {
            case .trendingMovies, .popularMovies, .topRatedMovies, .nowPlayingMovies, .upcomingMovies, .similarMovies, .movieRecommendations, .accountFavoriteMovies, .accountWatchlistMovies, .discoverMovies(_, _, _, _, _):
                let response: TMDBResponse<Movie> = try await TMDBService.shared.fetch(endpoint)
                self.items = response.results.filter { $0.posterPath != nil }.map { MediaItemWrapper(movie: $0) }

            case .trendingTV, .popularTV, .topRatedTV, .onTheAirTV, .airingTodayTV, .similarTV, .tvRecommendations, .accountFavoriteTV, .accountWatchlistTV, .discoverTV(_, _, _, _, _):
                let response: TMDBResponse<TVShow> = try await TMDBService.shared.fetch(endpoint)
                self.items = response.results.filter { $0.posterPath != nil }.map { MediaItemWrapper(tv: $0) }

            default:
                break
            }
            
        } catch {
            self.error = error.localizedDescription
        }
        
        isLoading = false
    }
}

// Wrapper to hold either Movie or TV for the grid
struct MediaItemWrapper: Identifiable {
    let id: Int
    let title: String
    let posterPath: String?
    let voteAverage: Double
    let type: MediaType
    let releaseDate: String?
    
    init(movie: Movie) {
        self.id = movie.id
        self.title = movie.title
        self.posterPath = movie.posterPath
        self.voteAverage = movie.voteAverage
        self.type = .movie
        self.releaseDate = movie.releaseDate
    }
    
    init(tv: TVShow) {
        self.id = tv.id
        self.title = tv.name
        self.posterPath = tv.posterPath
        self.voteAverage = tv.voteAverage
        self.type = .tv
        self.releaseDate = tv.firstAirDate
    }
}

// Extension to help matching
extension TMDBEndpoint {
    // Helper to identify likely type, though not perfect without explicit passing
    var isMovie: Bool {
        switch self {
        case .trendingMovies, .popularMovies, .topRatedMovies, .similarMovies: return true
        default: return false
        }
    }
}
