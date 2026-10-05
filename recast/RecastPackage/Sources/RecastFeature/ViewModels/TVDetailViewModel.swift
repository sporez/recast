import SwiftUI
import Combine

@MainActor
class TVDetailViewModel: ObservableObject {
    @Published var show: TVShow?
    @Published var cast: [CastMember] = []
    @Published var crew: [CrewMember] = []
    @Published var videos: [Video] = []
    @Published var similar: [TVShow] = []
    @Published var userRating: Double?
    @Published var isFavorite = false
    @Published var isWatchlist = false
    @Published var customLists: [TMDBList] = []
    @Published var listsContainingItem: Set<Int> = []  // IDs of custom lists containing this item
    @Published var isLoading = false
    @Published var error: String?
    @Published var successMessage: String?

    var isInAnyList: Bool {
        isFavorite || isWatchlist || !listsContainingItem.isEmpty
    }

    func isInList(_ listId: Int) -> Bool {
        listsContainingItem.contains(listId)
    }
    
    private let id: Int
    
    init(id: Int) {
        self.id = id
    }
    
    func load() async {
        isLoading = true
        error = nil
        successMessage = nil
        do {
            async let showResp: TVShow = TMDBService.shared.fetch(.tvDetails(id))
            async let creditsResp: Credits = TMDBService.shared.fetch(.tvAggregateCredits(id))
            async let videosResp: VideoResponse = TMDBService.shared.fetch(.tvVideos(id))
            async let similarResp: TMDBResponse<TVShow> = TMDBService.shared.fetch(.similarTV(id))
            async let externalIdsResp: ExternalIds = TMDBService.shared.fetch(.tvExternalIds(id))
            
            let (s, c, v, sim, ext) = try await (showResp, creditsResp, videosResp, similarResp, externalIdsResp)
            
            var updatedShow = s
            updatedShow.imdbId = ext.imdbId
            self.show = updatedShow
            
            self.cast = c.cast
            self.crew = c.crew
            
            // Filter and sort videos
            let allVideos = v.results.filter { $0.site == "YouTube" }
            self.videos = allVideos.sorted { v1, v2 in
                // Priority: Official Trailer > Trailer > Official Teaser > Teaser > Others
                
                func getScore(_ video: Video) -> Int {
                    var score = 0
                    if video.type == "Trailer" { score += 10 }
                    if video.type == "Teaser" { score += 5 }
                    if video.official { score += 2 }
                    return score
                }
                
                let v1Score = getScore(v1)
                let v2Score = getScore(v2)
                
                if v1Score != v2Score {
                    return v1Score > v2Score
                }
                
                // Secondary sort: Newest first (if dates exist), otherwise by name
                if let d1 = v1.publishedAt, let d2 = v2.publishedAt {
                    return d1 > d2
                }
                return v1.name < v2.name
            }
            
            self.similar = sim.results
            
            if AuthManager.shared.isAuthenticated {
                await loadAccountStates()
                await loadCustomLists()
            }
            
        } catch {
            self.error = error.localizedDescription
        }
        isLoading = false
    }
    
    func loadAccountStates() async {
        guard let sessionId = AuthManager.shared.sessionId else { return }
        do {
            let states: AccountStates = try await TMDBService.shared.fetch(.accountStatesTV(id: id, sessionId: sessionId))
            self.isFavorite = states.favorite
            self.isWatchlist = states.watchlist
            if case .rated(let value) = states.rated {
                self.userRating = value
            } else {
                self.userRating = nil
            }
        } catch {
            Log.data.error("Error loading account states: \(error.localizedDescription)")
        }
    }
    
    func loadCustomLists() async {
        guard let user = AuthManager.shared.currentUser, let sessionId = AuthManager.shared.sessionId else { return }

        var allLists: [TMDBList] = []

        // Try v4 Lists FIRST (requires v4 account ID from authorization)
        if let v4AccountId = AuthManager.shared.v4AccountId {
            do {
                let v4Response: TMDBListResponse = try await TMDBService.shared.fetch(.v4AccountLists(accountId: v4AccountId))
                allLists.append(contentsOf: v4Response.results)
            } catch {
                Log.data.error("Error loading v4 custom lists: \(error.localizedDescription)")
            }
        }

        // Try v3 Lists fallback
        do {
            let v3Response: V3ListResponse = try await TMDBService.shared.fetch(.accountLists(accountId: user.id, sessionId: sessionId))
            for list in v3Response.results {
                if !allLists.contains(where: { $0.id == list.id }) {
                    allLists.append(TMDBList(id: list.id, name: list.name, description: list.description ?? "", posterPath: list.posterPath, backdropPath: nil, itemCount: list.itemCount, averageRating: nil, runtime: nil, isPublic: true))
                }
            }
        } catch {
            Log.data.error("Error loading v3 custom lists: \(error.localizedDescription)")
        }

        self.customLists = allLists

        // Check which lists contain this item
        await checkListMembership(lists: allLists)
    }

    private func checkListMembership(lists: [TMDBList]) async {
        var containingLists: Set<Int> = []

        for list in lists {
            do {
                let status: ListItemStatusResponse = try await TMDBService.shared.fetch(
                    .v4ListItemStatus(listId: list.id, mediaId: id, mediaType: "tv")
                )
                if status.success {
                    containingLists.insert(list.id)
                }
            } catch {
                // Item not in list or error - continue
            }
        }

        self.listsContainingItem = containingLists
    }
    
    func toggleFavorite() async {
        guard let user = AuthManager.shared.currentUser, let sessionId = AuthManager.shared.sessionId else { return }
        let newValue = !isFavorite
        isFavorite = newValue
        do {
            let _: StatusResponse = try await TMDBService.shared.post(
                endpoint: .markFavorite(accountId: user.id, sessionId: sessionId),
                body: FavoriteRequest(mediaType: "tv", mediaId: id, favorite: newValue)
            )
            await TMDBService.shared.invalidateUserCache()
            successMessage = newValue ? "Added to Favorites" : "Removed from Favorites"
        } catch {
            isFavorite = !newValue
            self.error = "Failed to update Favorites"
        }
    }
    
    func toggleWatchlist() async {
        guard let user = AuthManager.shared.currentUser, let sessionId = AuthManager.shared.sessionId else { return }
        let newValue = !isWatchlist
        isWatchlist = newValue
        do {
            let _: StatusResponse = try await TMDBService.shared.post(
                endpoint: .addToWatchlist(accountId: user.id, sessionId: sessionId),
                body: WatchlistRequest(mediaType: "tv", mediaId: id, watchlist: newValue)
            )
            await TMDBService.shared.invalidateUserCache()
            successMessage = newValue ? "Added to Watch Later" : "Removed from Watch Later"
        } catch {
            isWatchlist = !newValue
            self.error = "Failed to update Watch Later"
        }
    }
    
    func addToList(_ list: TMDBList) async {
        do {
            let _: StatusResponse = try await TMDBService.shared.post(
                endpoint: .v4UpdateItems(listId: list.id),
                body: V4UpdateItemsRequest(items: [V4ListItemRequest(mediaType: "tv", mediaId: id)])
            )
            Log.data.debug("Successfully added TV show to list \(list.name)")
            await TMDBService.shared.invalidateUserCache()
            listsContainingItem.insert(list.id)
            successMessage = "Added to \(list.name)"
        } catch {
            Log.data.error("Add TV show to list failed: \(error.localizedDescription)")
            self.error = "Failed to add to \(list.name)"
        }
    }

    func removeFromList(_ list: TMDBList) async {
        do {
            let _: StatusResponse = try await TMDBService.shared.delete(
                endpoint: .v4RemoveItems(listId: list.id),
                body: V4UpdateItemsRequest(items: [V4ListItemRequest(mediaType: "tv", mediaId: id)])
            )
            Log.data.debug("Successfully removed TV show from list \(list.name)")
            await TMDBService.shared.invalidateUserCache()
            listsContainingItem.remove(list.id)
            successMessage = "Removed from \(list.name)"
        } catch {
            Log.data.error("Remove TV show from list failed: \(error.localizedDescription)")
            self.error = "Failed to remove from \(list.name)"
        }
    }

    func toggleListMembership(_ list: TMDBList) async {
        if isInList(list.id) {
            await removeFromList(list)
        } else {
            await addToList(list)
        }
    }
    
    func rate(value: Double) async {
        guard let sessionId = AuthManager.shared.sessionId else { return }
        // Optimistic update
        let originalRating = userRating
        userRating = value
        
        do {
            let _: StatusResponse = try await TMDBService.shared.post(endpoint: .rateTV(id: id, sessionId: sessionId), body: RatingRequestBody(value: value))
        } catch {
            userRating = originalRating
            self.error = "Failed to submit rating: \(error.localizedDescription)"
        }
    }
    
    func deleteRating() async {
        guard let sessionId = AuthManager.shared.sessionId else { return }
        let originalRating = userRating
        userRating = nil
        
        do {
            let _: StatusResponse = try await TMDBService.shared.delete(endpoint: .rateTV(id: id, sessionId: sessionId))
        } catch {
            userRating = originalRating
            self.error = "Failed to remove rating: \(error.localizedDescription)"
        }
    }
    
    var bestTrailer: Video? {
        return videos.first
    }
}
