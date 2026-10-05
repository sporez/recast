import SwiftUI
import Combine

struct ListSection: Identifiable, Sendable {
    let id = UUID()
    let type: ListType
    let items: [TMDBListItem]
}

@MainActor
class ListsViewModel: ObservableObject {
    @Published var allLists: [ListSection] = []
    @Published var isLoading = false
    @Published var error: String?
    
    func load(forceRefresh: Bool = false) async {
        guard let user = AuthManager.shared.currentUser, let sessionId = AuthManager.shared.sessionId else {
            return
        }
        
        isLoading = true
        error = nil
        let userId = user.id
        
        enum FetchResult: Sendable {
            case favorites([TMDBListItem])
            case watchlist([TMDBListItem])
            case custom([(list: TMDBList, items: [TMDBListItem])])
        }
        
        var loadedFavorites: [TMDBListItem] = []
        var loadedWatchlist: [TMDBListItem] = []
        var loadedCustomLists: [(list: TMDBList, items: [TMDBListItem])] = []
        
        // Use a task group or individual try-awaits to ensure one failure doesn't kill the whole view
        await withTaskGroup(of: FetchResult?.self) { group in
            // 1. Favorites
            group.addTask {
                do {
                    let movies: TMDBResponse<Movie> = try await TMDBService.shared.fetch(.accountFavoriteMovies(accountId: userId, sessionId: sessionId), bypassCache: forceRefresh)
                    let tv: TMDBResponse<TVShow> = try await TMDBService.shared.fetch(.accountFavoriteTV(accountId: userId, sessionId: sessionId), bypassCache: forceRefresh)
                    let combined = (movies.results.map { TMDBListItem(id: $0.id, mediaType: "movie", title: $0.title, name: nil, posterPath: $0.posterPath, backdropPath: $0.backdropPath, voteAverage: $0.voteAverage, overview: $0.overview, releaseDate: $0.releaseDate, firstAirDate: nil) } +
                                    tv.results.map { TMDBListItem(id: $0.id, mediaType: "tv", title: nil, name: $0.name, posterPath: $0.posterPath, backdropPath: $0.backdropPath, voteAverage: $0.voteAverage, overview: $0.overview, releaseDate: nil, firstAirDate: $0.firstAirDate) })
                                    .sorted(by: { $0.id > $1.id })
                    return .favorites(combined)
                } catch {
                    Log.data.error("ListsViewModel: Favorites fetch failed: \(error.localizedDescription)")
                    return nil
                }
            }
            
            // 2. Watchlist
            group.addTask {
                do {
                    let movies: TMDBResponse<Movie> = try await TMDBService.shared.fetch(.accountWatchlistMovies(accountId: userId, sessionId: sessionId), bypassCache: forceRefresh)
                    let tv: TMDBResponse<TVShow> = try await TMDBService.shared.fetch(.accountWatchlistTV(accountId: userId, sessionId: sessionId), bypassCache: forceRefresh)
                    let combined = (movies.results.map { TMDBListItem(id: $0.id, mediaType: "movie", title: $0.title, name: nil, posterPath: $0.posterPath, backdropPath: $0.backdropPath, voteAverage: $0.voteAverage, overview: $0.overview, releaseDate: $0.releaseDate, firstAirDate: nil) } +
                                    tv.results.map { TMDBListItem(id: $0.id, mediaType: "tv", title: nil, name: $0.name, posterPath: $0.posterPath, backdropPath: $0.backdropPath, voteAverage: $0.voteAverage, overview: $0.overview, releaseDate: nil, firstAirDate: $0.firstAirDate) })
                                    .sorted(by: { $0.id > $1.id })
                    return .watchlist(combined)
                } catch {
                    Log.data.error("ListsViewModel: Watchlist fetch failed: \(error.localizedDescription)")
                    return nil
                }
            }
            
            // 3. Custom Lists (v3)
            group.addTask {
                do {
                    let v3Response: V3ListResponse = try await TMDBService.shared.fetch(.accountLists(accountId: userId, sessionId: sessionId), bypassCache: forceRefresh)
                    var results: [(list: TMDBList, items: [TMDBListItem])] = []
                    
                    for v3List in v3Response.results {
                        do {
                            let detail: V3ListDetail = try await TMDBService.shared.fetch(.v3ListDetails(listId: v3List.id), bypassCache: forceRefresh)
                            let mappedList = TMDBList(id: v3List.id, name: v3List.name, description: v3List.description ?? "", posterPath: v3List.posterPath, backdropPath: nil, itemCount: v3List.itemCount, averageRating: nil, runtime: nil, isPublic: true)
                            results.append((list: mappedList, items: detail.items))
                        } catch {
                            Log.data.error("ListsViewModel: Failed to fetch detail for v3 list \(v3List.name): \(error.localizedDescription)")
                            // Still add the list header even if items fail
                            let mappedList = TMDBList(id: v3List.id, name: v3List.name, description: v3List.description ?? "", posterPath: v3List.posterPath, backdropPath: nil, itemCount: v3List.itemCount, averageRating: nil, runtime: nil, isPublic: true)
                            results.append((list: mappedList, items: []))
                        }
                    }
                    return .custom(results)
                } catch {
                    Log.data.error("ListsViewModel: v3 Custom Lists fetch failed: \(error.localizedDescription)")
                    return nil
                }
            }
            
            for await result in group {
                guard let result else { continue }
                switch result {
                case .favorites(let items):
                    loadedFavorites = items
                case .watchlist(let items):
                    loadedWatchlist = items
                case .custom(let listPairs):
                    loadedCustomLists = listPairs
                }
            }
        }
        
        var sections: [ListSection] = []
        if !loadedFavorites.isEmpty {
            sections.append(ListSection(type: .favorites, items: loadedFavorites))
        }
        if !loadedWatchlist.isEmpty {
            sections.append(ListSection(type: .watchlist, items: loadedWatchlist))
        }
        for pair in loadedCustomLists {
            if !pair.items.isEmpty {
                sections.append(ListSection(type: .custom(pair.list), items: pair.items))
            }
        }
        
        // Apply saved order
        let savedOrder = UserDefaults.standard.stringArray(forKey: "ListsViewOrder") ?? []
        if !savedOrder.isEmpty {
            var orderedSections: [ListSection] = []
            var remainingSections = sections
            
            for id in savedOrder {
                if let index = remainingSections.firstIndex(where: { $0.type.id == id }) {
                    orderedSections.append(remainingSections[index])
                    remainingSections.remove(at: index)
                }
            }
            
            // Append any new/remaining sections
            orderedSections.append(contentsOf: remainingSections)
            sections = orderedSections
        }
        
        self.allLists = sections
        isLoading = false
    }
    
    func reorder(from source: IndexSet, to destination: Int) {
        var newLists = allLists
        newLists.move(fromOffsets: source, toOffset: destination)
        allLists = newLists
        
        let orderIds = newLists.map { $0.type.id }
        UserDefaults.standard.set(orderIds, forKey: "ListsViewOrder")
    }
}
