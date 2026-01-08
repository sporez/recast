import SwiftUI
import Combine

@MainActor
class ListsViewModel: ObservableObject {
    @Published var favorites: [TMDBListItem] = []
    @Published var watchlist: [TMDBListItem] = []
    @Published var customLists: [(list: TMDBList, items: [TMDBListItem])] = []
    @Published var isLoading = false
    @Published var error: String?
    
    func load() async {
        guard let user = AuthManager.shared.currentUser, let sessionId = AuthManager.shared.sessionId else {
            return
        }
        
        isLoading = true
        error = nil
        let userId = user.id
        
        // Use a task group or individual try-awaits to ensure one failure doesn't kill the whole view
        await withTaskGroup(of: Void.self) { group in
            // 1. Favorites
            group.addTask {
                do {
                    let movies: TMDBResponse<Movie> = try await TMDBService.shared.fetch(.accountFavoriteMovies(accountId: userId, sessionId: sessionId))
                    let tv: TMDBResponse<TVShow> = try await TMDBService.shared.fetch(.accountFavoriteTV(accountId: userId, sessionId: sessionId))
                    let combined = (movies.results.map { TMDBListItem(id: $0.id, mediaType: "movie", title: $0.title, name: nil, posterPath: $0.posterPath, backdropPath: $0.backdropPath, voteAverage: $0.voteAverage, overview: $0.overview, releaseDate: $0.releaseDate, firstAirDate: nil) } +
                                    tv.results.map { TMDBListItem(id: $0.id, mediaType: "tv", title: nil, name: $0.name, posterPath: $0.posterPath, backdropPath: $0.backdropPath, voteAverage: $0.voteAverage, overview: $0.overview, releaseDate: nil, firstAirDate: $0.firstAirDate) })
                                    .sorted(by: { $0.id > $1.id })
                    
                    await MainActor.run { self.favorites = combined }
                } catch {
                    print("ListsViewModel: Favorites fetch failed: \(error)")
                }
            }
            
            // 2. Watchlist
            group.addTask {
                do {
                    let movies: TMDBResponse<Movie> = try await TMDBService.shared.fetch(.accountWatchlistMovies(accountId: userId, sessionId: sessionId))
                    let tv: TMDBResponse<TVShow> = try await TMDBService.shared.fetch(.accountWatchlistTV(accountId: userId, sessionId: sessionId))
                    let combined = (movies.results.map { TMDBListItem(id: $0.id, mediaType: "movie", title: $0.title, name: nil, posterPath: $0.posterPath, backdropPath: $0.backdropPath, voteAverage: $0.voteAverage, overview: $0.overview, releaseDate: $0.releaseDate, firstAirDate: nil) } +
                                    tv.results.map { TMDBListItem(id: $0.id, mediaType: "tv", title: nil, name: $0.name, posterPath: $0.posterPath, backdropPath: $0.backdropPath, voteAverage: $0.voteAverage, overview: $0.overview, releaseDate: nil, firstAirDate: $0.firstAirDate) })
                                    .sorted(by: { $0.id > $1.id })
                    
                    await MainActor.run { self.watchlist = combined }
                } catch {
                    print("ListsViewModel: Watchlist fetch failed: \(error)")
                }
            }
            
            // 3. Custom Lists (v3)
            group.addTask {
                do {
                    let v3Response: V3ListResponse = try await TMDBService.shared.fetch(.accountLists(accountId: userId, sessionId: sessionId))
                    var results: [(list: TMDBList, items: [TMDBListItem])] = []
                    
                    for v3List in v3Response.results {
                        do {
                            let detail: V3ListDetail = try await TMDBService.shared.fetch(.v3ListDetails(listId: v3List.id))
                            let mappedList = TMDBList(id: v3List.id, name: v3List.name, description: v3List.description ?? "", posterPath: v3List.posterPath, backdropPath: nil, itemCount: v3List.itemCount, averageRating: nil, runtime: nil, isPublic: true)
                            results.append((list: mappedList, items: detail.items))
                        } catch {
                            print("ListsViewModel: Failed to fetch detail for v3 list \(v3List.name): \(error)")
                            // Still add the list header even if items fail
                            let mappedList = TMDBList(id: v3List.id, name: v3List.name, description: v3List.description ?? "", posterPath: v3List.posterPath, backdropPath: nil, itemCount: v3List.itemCount, averageRating: nil, runtime: nil, isPublic: true)
                            results.append((list: mappedList, items: []))
                        }
                    }
                    
                    await MainActor.run { self.customLists = results }
                } catch {
                    print("ListsViewModel: v3 Custom Lists fetch failed: \(error)")
                }
            }
        }
        
        isLoading = false
    }
}
