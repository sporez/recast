import Foundation
import SwiftUI
import Combine

@MainActor
class SearchViewModel: ObservableObject {
    @Published var query = ""
    @Published var results: [SearchItem] = []
    @Published var suggestedCollections: [DiscoveryCollection] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private var searchTask: Task<Void, Never>?
    
    init() {
        Task {
            await loadSuggestions()
        }
    }
    
    func loadSuggestions() async {
        // Define available pools - all TMDB list endpoints
        let movieOptions: [(String, TMDBEndpoint)] = [
            ("Trending Movies", .trendingMovies),
            ("Popular Movies", .popularMovies),
            ("Top Rated Movies", .topRatedMovies),
            ("Now Playing", .nowPlayingMovies),
            ("Upcoming Movies", .upcomingMovies)
        ]

        let tvOptions: [(String, TMDBEndpoint)] = [
            ("Trending TV", .trendingTV),
            ("Popular TV Shows", .popularTV),
            ("Top Rated TV", .topRatedTV),
            ("On The Air", .onTheAirTV),
            ("Airing Today", .airingTodayTV)
        ]

        // Randomly pick 3 distinct options
        var allOptions = movieOptions.map { ($0.0, $0.1, true) } + tvOptions.map { ($0.0, $0.1, false) } // bool isMovie
        allOptions.shuffle()
        let selected = Array(allOptions.prefix(3))
        
        var collections: [DiscoveryCollection] = []
        
        for (title, endpoint, isMovie) in selected {
            do {
                if isMovie {
                    let response: TMDBResponse<Movie> = try await TMDBService.shared.fetch(endpoint)
                    let items = response.results.prefix(10).map { SearchItem.movie($0) }
                    collections.append(DiscoveryCollection(id: title, title: title, items: items))
                } else {
                    let response: TMDBResponse<TVShow> = try await TMDBService.shared.fetch(endpoint)
                    let items = response.results.prefix(10).map { SearchItem.tv($0) }
                    collections.append(DiscoveryCollection(id: title, title: title, items: items))
                }
            } catch {
                Log.data.error("Failed to fetch suggestion \(title): \(error.localizedDescription)")
            }
        }
        
        self.suggestedCollections = collections
    }
    
    func search() async {
        searchTask?.cancel()
        
        let currentQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !currentQuery.isEmpty else {
            results = []
            isLoading = false
            return
        }
        
        searchTask = Task {
            isLoading = true
            errorMessage = nil
            
            defer { 
                if !Task.isCancelled {
                    isLoading = false 
                }
            }
            
            do {
                // Debounce
                try await Task.sleep(nanoseconds: 500_000_000) // 0.5s
                
                if Task.isCancelled { 
                    return 
                }
                
                // Fetch
                let response: TMDBResponse<SearchResult> = try await TMDBService.shared.fetch(.search(currentQuery))
                
                if Task.isCancelled { return }
                
                // Filter and map results
                self.results = response.results.compactMap { result in
                    if let movie = result.movie, !movie.title.isEmpty, movie.posterPath != nil {
                        return .movie(movie)
                    } else if let tv = result.tv, !tv.name.isEmpty, tv.posterPath != nil {
                        return .tv(tv)
                    }
                    return nil
                }
            } catch is CancellationError {
                return
            } catch {
                if !Task.isCancelled {
                    self.errorMessage = error.localizedDescription
                }
            }
        }
        await searchTask?.value
    }
}

struct DiscoveryCollection: Identifiable {
    let id: String
    let title: String
    let items: [SearchItem]
}

enum SearchItem: Identifiable {
    case movie(Movie)
    case tv(TVShow)
    
    var id: String {
        switch self {
        case .movie(let m): return "m-\(m.id)"
        case .tv(let t): return "t-\(t.id)"
        }
    }
}

// Helper for multi-search
struct SearchResult: Codable {
    let mediaType: String
    let movie: Movie?
    let tv: TVShow?
    let person: PersonSearchResult? 
    
    enum CodingKeys: String, CodingKey {
        case mediaType = "media_type"
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        mediaType = try container.decode(String.self, forKey: .mediaType)
        
        switch mediaType {
        case "movie":
            movie = try Movie(from: decoder)
            tv = nil
            person = nil
        case "tv":
            tv = try TVShow(from: decoder)
            movie = nil
            person = nil
        case "person":
             person = try PersonSearchResult(from: decoder)
             movie = nil
             tv = nil
        default:
            movie = nil
            tv = nil
            person = nil
        }
    }
}

// Minimal person struct just for decoding
struct PersonSearchResult: Codable {
    let id: Int
    let name: String
}
