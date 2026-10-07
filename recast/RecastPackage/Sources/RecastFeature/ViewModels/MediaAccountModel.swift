import Foundation
import Observation

/// The signed-in user's credentials needed for account actions.
struct AccountSession: Sendable, Equatable {
    let sessionId: String
    /// v3 account id; loaded asynchronously after sign-in, so briefly nil
    let accountId: Int?
    /// v4 account id, present once list write access is authorized
    let v4AccountId: String?

    @MainActor static var current: AccountSession? {
        guard let sessionId = AuthManager.shared.sessionId, !sessionId.isEmpty else { return nil }
        return AccountSession(sessionId: sessionId,
                              accountId: AuthManager.shared.currentUser?.id,
                              v4AccountId: AuthManager.shared.v4AccountId)
    }
}

/// Favorites, watchlist, custom-list membership and rating for one movie or TV show.
/// Shared by the detail screens and the Add to List sheet.
@MainActor
@Observable
final class MediaAccountModel {
    enum PendingAction: Hashable {
        case favorite, watchlist, rating
        case list(Int)
    }

    let mediaId: Int
    let mediaType: MediaType

    private(set) var isFavorite = false
    private(set) var isWatchlist = false
    private(set) var userRating: Double?
    private(set) var customLists: [TMDBList] = []
    /// Custom lists can only be changed with list access (v4 authorization)
    private(set) var hasListAccess = false
    private(set) var listsContainingItem: Set<Int> = []
    private(set) var isLoading = false
    /// Actions in flight; repeated taps are ignored until they finish
    private(set) var pendingActions: Set<PendingAction> = []
    var successMessage: String?
    var errorMessage: String?

    @ObservationIgnored private let client: any TMDBClient
    @ObservationIgnored private let sessionProvider: @MainActor () -> AccountSession?

    init(mediaId: Int, mediaType: MediaType,
         client: any TMDBClient = TMDBService.shared,
         sessionProvider: @escaping @MainActor () -> AccountSession? = { AccountSession.current }) {
        self.mediaId = mediaId
        self.mediaType = mediaType
        self.client = client
        self.sessionProvider = sessionProvider
    }

    var isInAnyList: Bool {
        isFavorite || isWatchlist || !listsContainingItem.isEmpty
    }

    func isInList(_ listId: Int) -> Bool {
        listsContainingItem.contains(listId)
    }

    func isPending(_ action: PendingAction) -> Bool {
        pendingActions.contains(action)
    }

    // MARK: - Loading

    func load() async {
        guard let session = sessionProvider() else {
            reset()
            return
        }
        isLoading = true
        async let states: Void = loadAccountStates(session)
        async let lists: Void = loadCustomLists(session)
        _ = await (states, lists)
        isLoading = false
    }

    private func reset() {
        hasListAccess = false
        isFavorite = false
        isWatchlist = false
        userRating = nil
        customLists = []
        listsContainingItem = []
    }

    private func loadAccountStates(_ session: AccountSession) async {
        let endpoint: TMDBEndpoint = mediaType == .tv
            ? .accountStatesTV(id: mediaId, sessionId: session.sessionId)
            : .accountStatesMovie(id: mediaId, sessionId: session.sessionId)
        do {
            let states: AccountStates = try await client.fetch(endpoint)
            isFavorite = states.favorite
            isWatchlist = states.watchlist
            if case .rated(let value) = states.rated {
                userRating = value
            } else {
                userRating = nil
            }
        } catch {
            Log.data.error("Error loading account states: \(error.localizedDescription)")
        }
    }

    private func loadCustomLists(_ session: AccountSession) async {
        // Adding to a list goes through TMDB's v4 API; without list access it would fail,
        // so don't offer lists at all
        hasListAccess = session.v4AccountId != nil
        guard hasListAccess else {
            customLists = []
            listsContainingItem = []
            return
        }
        var lists: [TMDBList] = []

        // v4 lists first (requires v4 authorization)
        if let v4AccountId = session.v4AccountId {
            do {
                let response: TMDBListResponse = try await client.fetch(.v4AccountLists(accountId: v4AccountId))
                lists.append(contentsOf: response.results)
            } catch {
                Log.data.error("Error loading v4 custom lists: \(error.localizedDescription)")
            }
        }

        // v3 lists fill in anything v4 didn't return
        if let accountId = session.accountId {
            do {
                let response: TMDBListResponse = try await client.fetch(.accountLists(accountId: accountId, sessionId: session.sessionId))
                lists += response.results.filter { list in !lists.contains { $0.id == list.id } }
            } catch {
                Log.data.error("Error loading v3 custom lists: \(error.localizedDescription)")
            }
        }

        customLists = lists
        listsContainingItem = await membership(in: lists)
    }

    /// Checks every list concurrently rather than one request at a time.
    private func membership(in lists: [TMDBList]) async -> Set<Int> {
        let client = self.client
        let mediaId = self.mediaId
        let mediaType = self.mediaType.rawValue
        return await withTaskGroup(of: Int?.self) { group in
            for list in lists {
                group.addTask {
                    let status: ListItemStatusResponse? = try? await client.fetch(
                        .v4ListItemStatus(listId: list.id, mediaId: mediaId, mediaType: mediaType))
                    return status?.success == true ? list.id : nil
                }
            }
            var containing: Set<Int> = []
            for await listId in group {
                if let listId { containing.insert(listId) }
            }
            return containing
        }
    }

    // MARK: - Actions

    func toggleFavorite() async {
        guard let session = sessionProvider(), let accountId = session.accountId,
              begin(.favorite) else { return }
        defer { end(.favorite) }

        let newValue = !isFavorite
        isFavorite = newValue
        do {
            let _: StatusResponse = try await client.post(
                endpoint: .markFavorite(accountId: accountId, sessionId: session.sessionId),
                body: FavoriteRequest(mediaType: mediaType.rawValue, mediaId: mediaId, favorite: newValue))
            await client.invalidateUserCache()
            successMessage = newValue ? "Added to Favorites" : "Removed from Favorites"
        } catch {
            isFavorite = !newValue
            report("Couldn't update Favorites", error)
        }
    }

    func toggleWatchlist() async {
        guard let session = sessionProvider(), let accountId = session.accountId,
              begin(.watchlist) else { return }
        defer { end(.watchlist) }

        let newValue = !isWatchlist
        isWatchlist = newValue
        do {
            let _: StatusResponse = try await client.post(
                endpoint: .addToWatchlist(accountId: accountId, sessionId: session.sessionId),
                body: WatchlistRequest(mediaType: mediaType.rawValue, mediaId: mediaId, watchlist: newValue))
            await client.invalidateUserCache()
            successMessage = newValue ? "Added to Watchlist" : "Removed from Watchlist"
        } catch {
            isWatchlist = !newValue
            report("Couldn't update Watchlist", error)
        }
    }

    func toggleListMembership(_ list: TMDBList) async {
        guard begin(.list(list.id)) else { return }
        defer { end(.list(list.id)) }

        let items = V4UpdateItemsRequest(items: [V4ListItemRequest(mediaType: mediaType.rawValue, mediaId: mediaId)])
        let isRemoving = isInList(list.id)
        do {
            if isRemoving {
                let _: StatusResponse = try await client.delete(endpoint: .v4RemoveItems(listId: list.id), body: items)
                listsContainingItem.remove(list.id)
                successMessage = "Removed from \(list.name)"
            } else {
                let _: StatusResponse = try await client.post(endpoint: .v4UpdateItems(listId: list.id), body: items)
                listsContainingItem.insert(list.id)
                successMessage = "Added to \(list.name)"
            }
            await client.invalidateUserCache()
        } catch {
            report(isRemoving ? "Couldn't remove from \(list.name)" : "Couldn't add to \(list.name)", error)
        }
    }

    func rate(value: Double) async {
        guard let session = sessionProvider(), begin(.rating) else { return }
        defer { end(.rating) }

        let originalRating = userRating
        userRating = value
        do {
            let _: StatusResponse = try await client.post(endpoint: ratingEndpoint(session),
                                                          body: RatingRequestBody(value: value))
        } catch {
            userRating = originalRating
            report("Couldn't submit rating", error)
        }
    }

    func deleteRating() async {
        guard let session = sessionProvider(), begin(.rating) else { return }
        defer { end(.rating) }

        let originalRating = userRating
        userRating = nil
        do {
            let _: StatusResponse = try await client.delete(endpoint: ratingEndpoint(session))
        } catch {
            userRating = originalRating
            report("Couldn't remove rating", error)
        }
    }

    // MARK: - Helpers

    private func ratingEndpoint(_ session: AccountSession) -> TMDBEndpoint {
        mediaType == .tv
            ? .rateTV(id: mediaId, sessionId: session.sessionId)
            : .rateMovie(id: mediaId, sessionId: session.sessionId)
    }

    private func begin(_ action: PendingAction) -> Bool {
        pendingActions.insert(action).inserted
    }

    private func end(_ action: PendingAction) {
        pendingActions.remove(action)
    }

    private func report(_ summary: String, _ error: Error) {
        Log.data.error("\(summary, privacy: .public): \(error.localizedDescription)")
        successMessage = nil
        errorMessage = "\(summary). \(error.localizedDescription)"
    }
}
