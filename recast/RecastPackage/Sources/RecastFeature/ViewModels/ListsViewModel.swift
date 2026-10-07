import Foundation
import Observation

/// One list on the Lists tab: Watchlist, Favorites or a custom list, with what its row shows.
struct ListSection: Identifiable, Sendable {
    let type: ListType
    /// The first page of items, newest saved first (posters for the row come from these)
    let items: [TMDBListItem]
    /// Total items in the list, not just the first page
    let count: Int
    /// When a custom list last changed (v4 lists only)
    let updatedAt: String?

    /// Stable across reloads so SwiftUI keeps scroll position and animations
    var id: String { type.id }

    /// Up to three posters for the row's poster fan.
    var posterPaths: [String] {
        Array(items.compactMap(\.posterPath).prefix(3))
    }

    /// "today", "yesterday" or "Mar 1" for when a custom list last changed.
    func updatedText(today: Date = Date(), calendar: Calendar = .current) -> String? {
        guard let updatedAt, let date = DateUtils.inputFormatter.date(from: String(updatedAt.prefix(10))) else { return nil }
        if calendar.isDate(date, inSameDayAs: today) { return "today" }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: today), calendar.isDate(date, inSameDayAs: yesterday) {
            return "yesterday"
        }
        return DateUtils.cardDate(String(updatedAt.prefix(10)), relativeTo: today, calendar: calendar)
    }
}

@MainActor
@Observable
final class ListsViewModel {
    private(set) var allLists: [ListSection] = []
    private(set) var isLoading = false
    private(set) var error: String?
    /// A rename or delete failed; shown as an alert
    var actionError: String?

    @ObservationIgnored private let client: any TMDBClient
    @ObservationIgnored private let sessionProvider: @MainActor () -> AccountSession?

    init(client: any TMDBClient = TMDBService.shared,
         sessionProvider: @escaping @MainActor () -> AccountSession? = { AccountSession.current }) {
        self.client = client
        self.sessionProvider = sessionProvider
    }

    private struct Combined: Sendable {
        let items: [TMDBListItem]
        let count: Int
    }

    private enum FetchResult: Sendable {
        case favorites(Combined)
        case watchlist(Combined)
        case custom([(list: TMDBList, items: [TMDBListItem])])
        case failed(String)
    }

    func load(forceRefresh: Bool = false) async {
        guard let session = sessionProvider(), let accountId = session.accountId else {
            // Signed out (or account still loading): don't keep showing the previous user's lists
            allLists = []
            error = nil
            return
        }

        isLoading = true
        defer { isLoading = false }
        let sessionId = session.sessionId
        let v4AccountId = session.v4AccountId
        let client = self.client

        var favorites: Combined?
        var watchlist: Combined?
        var customLists: [(list: TMDBList, items: [TMDBListItem])] = []
        var failures: [String] = []

        // Each group fails independently so one error doesn't hide the others
        await withTaskGroup(of: FetchResult.self) { group in
            group.addTask {
                do {
                    return .favorites(try await Self.combined(
                        movies: .accountFavoriteMovies(accountId: accountId, sessionId: sessionId),
                        tv: .accountFavoriteTV(accountId: accountId, sessionId: sessionId),
                        client: client, bypassCache: forceRefresh))
                } catch {
                    Log.data.error("Favorites fetch failed: \(error.localizedDescription)")
                    return .failed(error.localizedDescription)
                }
            }

            group.addTask {
                do {
                    return .watchlist(try await Self.combined(
                        movies: .accountWatchlistMovies(accountId: accountId, sessionId: sessionId),
                        tv: .accountWatchlistTV(accountId: accountId, sessionId: sessionId),
                        client: client, bypassCache: forceRefresh))
                } catch {
                    Log.data.error("Watchlist fetch failed: \(error.localizedDescription)")
                    return .failed(error.localizedDescription)
                }
            }

            group.addTask {
                do {
                    // v4 lists include item counts and when each list last changed
                    let endpoint: TMDBEndpoint = v4AccountId.map { .v4AccountLists(accountId: $0) }
                        ?? .accountLists(accountId: accountId, sessionId: sessionId)
                    let response: TMDBListResponse = try await client.fetch(endpoint, bypassCache: forceRefresh)
                    return .custom(await Self.customListContents(response.results, client: client, bypassCache: forceRefresh))
                } catch {
                    Log.data.error("Custom lists fetch failed: \(error.localizedDescription)")
                    return .failed(error.localizedDescription)
                }
            }

            for await result in group {
                switch result {
                case .favorites(let combined): favorites = combined
                case .watchlist(let combined): watchlist = combined
                case .custom(let lists): customLists = lists
                case .failed(let message): failures.append(message)
                }
            }
        }

        guard !Task.isCancelled else { return }

        if failures.count == 3 {
            // Nothing loaded: keep what was showing and report the failure
            error = failures.first
            return
        }

        // Watchlist and Favorites first, then custom lists in the account's order. Empty lists
        // are kept: an empty list is where adding starts.
        var sections: [ListSection] = []
        if let watchlist {
            sections.append(ListSection(type: .watchlist, items: watchlist.items, count: watchlist.count, updatedAt: nil))
        }
        if let favorites {
            sections.append(ListSection(type: .favorites, items: favorites.items, count: favorites.count, updatedAt: nil))
        }
        for pair in customLists {
            sections.append(ListSection(type: .custom(pair.list), items: pair.items,
                                        count: max(pair.list.itemCount, pair.items.count), updatedAt: pair.list.updatedAt))
        }

        allLists = sections
        error = failures.isEmpty ? nil : "Some lists couldn't be loaded."
    }

    // MARK: - Managing custom lists

    /// Renames a custom list (needs list access). Returns whether it worked.
    @discardableResult
    func rename(_ list: TMDBList, to name: String) async -> Bool {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed != list.name else { return false }
        do {
            let _: StatusResponse = try await client.put(endpoint: .v4UpdateList(listId: list.id),
                                                         body: UpdateListRequest(name: trimmed))
            await client.invalidateUserCache()
            await load(forceRefresh: true)
            return true
        } catch {
            Log.data.error("Rename list failed: \(error.localizedDescription)")
            actionError = "Couldn't rename \(list.name). \(error.localizedDescription)"
            return false
        }
    }

    /// Deletes a custom list for good (needs list access). Returns whether it worked.
    @discardableResult
    func delete(_ list: TMDBList) async -> Bool {
        do {
            let _: StatusResponse = try await client.delete(endpoint: .v4DeleteList(listId: list.id))
            await client.invalidateUserCache()
            allLists.removeAll { $0.id == ListType.custom(list).id }
            await load(forceRefresh: true)
            return true
        } catch {
            Log.data.error("Delete list failed: \(error.localizedDescription)")
            actionError = "Couldn't delete \(list.name). \(error.localizedDescription)"
            return false
        }
    }

    /// Movies and TV shows from a pair of account endpoints. Each comes newest saved first;
    /// TMDB doesn't say when items across the two were saved, so they're interleaved.
    private nonisolated static func combined(movies: TMDBEndpoint, tv: TMDBEndpoint,
                                             client: any TMDBClient, bypassCache: Bool) async throws -> Combined {
        async let movieResponse: TMDBResponse<Movie> = client.fetch(movies, bypassCache: bypassCache)
        async let tvResponse: TMDBResponse<TVShow> = client.fetch(tv, bypassCache: bypassCache)
        let (movieResults, tvResults) = try await (movieResponse, tvResponse)

        let movieItems = movieResults.results.map {
            TMDBListItem(id: $0.id, mediaType: "movie", title: $0.title, name: nil, posterPath: $0.posterPath,
                         backdropPath: $0.backdropPath, voteAverage: $0.voteAverage, overview: $0.overview,
                         releaseDate: $0.releaseDate, firstAirDate: nil)
        }
        let tvItems = tvResults.results.map {
            TMDBListItem(id: $0.id, mediaType: "tv", title: nil, name: $0.name, posterPath: $0.posterPath,
                         backdropPath: $0.backdropPath, voteAverage: $0.voteAverage, overview: $0.overview,
                         releaseDate: nil, firstAirDate: $0.firstAirDate)
        }
        return Combined(items: interleave(movieItems, tvItems),
                        count: movieResults.totalResults + tvResults.totalResults)
    }

    nonisolated static func interleave<T>(_ first: [T], _ second: [T]) -> [T] {
        var result: [T] = []
        result.reserveCapacity(first.count + second.count)
        for index in 0..<max(first.count, second.count) {
            if index < first.count { result.append(first[index]) }
            if index < second.count { result.append(second[index]) }
        }
        return result
    }

    /// Fetches every list's items concurrently, preserving the account's list order.
    private nonisolated static func customListContents(_ lists: [TMDBList], client: any TMDBClient,
                                                       bypassCache: Bool) async -> [(list: TMDBList, items: [TMDBListItem])] {
        await withTaskGroup(of: (Int, TMDBList, [TMDBListItem]).self) { group in
            for (index, list) in lists.enumerated() {
                group.addTask {
                    // Empty lists have nothing to fetch
                    guard list.itemCount > 0 else { return (index, list, []) }
                    do {
                        let detail: V3ListDetail = try await client.fetch(.v3ListDetails(listId: list.id), bypassCache: bypassCache)
                        return (index, list, detail.items)
                    } catch {
                        Log.data.error("Failed to fetch detail for list \(list.name): \(error.localizedDescription)")
                        return (index, list, [])
                    }
                }
            }
            var results: [(Int, TMDBList, [TMDBListItem])] = []
            for await result in group {
                results.append(result)
            }
            return results.sorted { $0.0 < $1.0 }.map { (list: $0.1, items: $0.2) }
        }
    }
}
