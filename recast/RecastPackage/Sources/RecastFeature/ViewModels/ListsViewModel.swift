import Foundation
import Observation

struct ListSection: Identifiable, Sendable {
    let type: ListType
    let items: [TMDBListItem]

    /// Stable across reloads so SwiftUI keeps scroll position and animations
    var id: String { type.id }
}

@MainActor
@Observable
final class ListsViewModel {
    private(set) var allLists: [ListSection] = []
    private(set) var isLoading = false
    private(set) var error: String?

    @ObservationIgnored private let client: any TMDBClient
    @ObservationIgnored private let sessionProvider: @MainActor () -> AccountSession?

    init(client: any TMDBClient = TMDBService.shared,
         sessionProvider: @escaping @MainActor () -> AccountSession? = { AccountSession.current }) {
        self.client = client
        self.sessionProvider = sessionProvider
    }

    private enum FetchResult: Sendable {
        case favorites([TMDBListItem])
        case watchlist([TMDBListItem])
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
        let client = self.client

        var loadedFavorites: [TMDBListItem] = []
        var loadedWatchlist: [TMDBListItem] = []
        var loadedCustomLists: [(list: TMDBList, items: [TMDBListItem])] = []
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
                    let response: V3ListResponse = try await client.fetch(.accountLists(accountId: accountId, sessionId: sessionId), bypassCache: forceRefresh)
                    return .custom(await Self.customListContents(response.results, client: client, bypassCache: forceRefresh))
                } catch {
                    Log.data.error("Custom lists fetch failed: \(error.localizedDescription)")
                    return .failed(error.localizedDescription)
                }
            }

            for await result in group {
                switch result {
                case .favorites(let items): loadedFavorites = items
                case .watchlist(let items): loadedWatchlist = items
                case .custom(let lists): loadedCustomLists = lists
                case .failed(let message): failures.append(message)
                }
            }
        }

        guard !Task.isCancelled else { return }

        var sections: [ListSection] = []
        if !loadedFavorites.isEmpty {
            sections.append(ListSection(type: .favorites, items: loadedFavorites))
        }
        if !loadedWatchlist.isEmpty {
            sections.append(ListSection(type: .watchlist, items: loadedWatchlist))
        }
        for pair in loadedCustomLists where !pair.items.isEmpty {
            sections.append(ListSection(type: .custom(pair.list), items: pair.items))
        }

        if failures.count == 3 {
            // Nothing loaded: keep what was showing and report the failure
            error = failures.first
            return
        }

        allLists = applySavedOrder(sections)
        error = failures.isEmpty ? nil : "Some lists couldn't be loaded."
    }

    /// Movies and TV shows from a pair of account endpoints, merged into one list.
    private nonisolated static func combined(movies: TMDBEndpoint, tv: TMDBEndpoint,
                                             client: any TMDBClient, bypassCache: Bool) async throws -> [TMDBListItem] {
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
        return (movieItems + tvItems).sorted { $0.id > $1.id }
    }

    /// Fetches every list's items concurrently, preserving the account's list order.
    private nonisolated static func customListContents(_ lists: [V3List], client: any TMDBClient,
                                                       bypassCache: Bool) async -> [(list: TMDBList, items: [TMDBListItem])] {
        await withTaskGroup(of: (Int, TMDBList, [TMDBListItem]).self) { group in
            for (index, v3List) in lists.enumerated() {
                group.addTask {
                    let list = TMDBList(id: v3List.id, name: v3List.name, description: v3List.description ?? "",
                                        posterPath: v3List.posterPath, backdropPath: nil, itemCount: v3List.itemCount,
                                        averageRating: nil, runtime: nil, isPublic: true)
                    do {
                        let detail: V3ListDetail = try await client.fetch(.v3ListDetails(listId: v3List.id), bypassCache: bypassCache)
                        return (index, list, detail.items)
                    } catch {
                        Log.data.error("Failed to fetch detail for list \(v3List.name): \(error.localizedDescription)")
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

    private func applySavedOrder(_ sections: [ListSection]) -> [ListSection] {
        let savedOrder = UserDefaults.standard.stringArray(forKey: "ListsViewOrder") ?? []
        guard !savedOrder.isEmpty else { return sections }

        var orderedSections: [ListSection] = []
        var remainingSections = sections
        for id in savedOrder {
            if let index = remainingSections.firstIndex(where: { $0.id == id }) {
                orderedSections.append(remainingSections.remove(at: index))
            }
        }
        // Append any new/remaining sections
        return orderedSections + remainingSections
    }
}
