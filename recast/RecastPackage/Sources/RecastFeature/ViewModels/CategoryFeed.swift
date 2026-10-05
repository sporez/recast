import Foundation

/// Builds the paginated feed behind a "See all" category screen.
enum CategoryFeed {
    struct UnsupportedEndpoint: LocalizedError {
        var errorDescription: String? { "This list can't be shown." }
    }

    @MainActor static func results(for endpoint: TMDBEndpoint, client: any TMDBClient = TMDBService.shared) -> PagedResults<MediaItemWrapper> {
        PagedResults { page in
            try await fetchPage(page, of: endpoint, client: client)
        }
    }

    static func fetchPage(_ page: Int, of endpoint: TMDBEndpoint, client: any TMDBClient) async throws -> PagedResults<MediaItemWrapper>.Page {
        switch endpoint {
        case .trendingMovies, .popularMovies, .topRatedMovies, .nowPlayingMovies, .upcomingMovies, .similarMovies,
             .movieRecommendations, .accountFavoriteMovies, .accountWatchlistMovies, .discoverMovies:
            let response: TMDBResponse<Movie> = try await client.fetch(endpoint.page(page))
            return .init(items: response.results.filter { $0.posterPath != nil }.map(MediaItemWrapper.init(movie:)),
                         totalPages: response.totalPages)

        case .trendingTV, .popularTV, .topRatedTV, .onTheAirTV, .airingTodayTV, .similarTV,
             .tvRecommendations, .accountFavoriteTV, .accountWatchlistTV, .discoverTV:
            let response: TMDBResponse<TVShow> = try await client.fetch(endpoint.page(page))
            return .init(items: response.results.filter { $0.posterPath != nil }.map(MediaItemWrapper.init(tv:)),
                         totalPages: response.totalPages)

        default:
            throw UnsupportedEndpoint()
        }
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
