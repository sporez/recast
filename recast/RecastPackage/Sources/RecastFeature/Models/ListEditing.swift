import Foundation

/// How a list's items are ordered.
enum ListSortOrder: String, CaseIterable, Identifiable, Sendable {
    case newestAdded, oldestAdded, title, release, rating

    var id: String { rawValue }

    var title: String {
        switch self {
        case .newestAdded: "Newest Added"
        case .oldestAdded: "Oldest Added"
        case .title: "Title"
        case .release: "Release Date"
        case .rating: "Rating"
        }
    }

    /// Watchlist and Favorites can only be ordered by when items were saved.
    static let accountListOptions: [ListSortOrder] = [.newestAdded, .oldestAdded]

    /// TMDB's v4 list sort for custom lists.
    var v4SortBy: String {
        switch self {
        case .newestAdded: "original_order.desc"
        case .oldestAdded: "original_order.asc"
        case .title: "title.asc"
        case .release: "primary_release_date.desc"
        case .rating: "vote_average.desc"
        }
    }
}

/// Which kinds of title a list shows.
enum ListFilter: String, CaseIterable, Identifiable, Sendable {
    case all, movies, tv

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all: "All"
        case .movies: "Movies"
        case .tv: "TV"
        }
    }

    func includes(_ item: TMDBListItem) -> Bool {
        switch self {
        case .all: true
        case .movies: item.mediaTypeOrDefault == "movie"
        case .tv: item.mediaTypeOrDefault == "tv"
        }
    }
}

/// Removing a title from Watchlist, Favorites or a custom list.
enum ListEditing {
    enum Target: Sendable {
        case watchlist, favorites
        case custom(listID: Int)
    }

    /// Quick save from a poster's long-press menu. Add-only: adding something already saved
    /// is harmless, so the menu doesn't need to look up the title's state first.
    static func add(id: Int, type: MediaType, to target: Target, session: AccountSession,
                    client: any TMDBClient) async throws {
        guard let accountId = session.accountId else { throw TMDBError.invalidResponse }
        switch target {
        case .watchlist:
            let _: StatusResponse = try await client.post(
                endpoint: .addToWatchlist(accountId: accountId, sessionId: session.sessionId),
                body: WatchlistRequest(mediaType: type.rawValue, mediaId: id, watchlist: true))
        case .favorites:
            let _: StatusResponse = try await client.post(
                endpoint: .markFavorite(accountId: accountId, sessionId: session.sessionId),
                body: FavoriteRequest(mediaType: type.rawValue, mediaId: id, favorite: true))
        case .custom:
            return
        }
        await client.invalidateUserCache()
    }

    static func remove(_ item: TMDBListItem, from target: Target, session: AccountSession,
                       client: any TMDBClient) async throws {
        let mediaType = item.mediaTypeOrDefault
        switch target {
        case .watchlist:
            guard let accountId = session.accountId else { throw TMDBError.invalidResponse }
            let _: StatusResponse = try await client.post(
                endpoint: .addToWatchlist(accountId: accountId, sessionId: session.sessionId),
                body: WatchlistRequest(mediaType: mediaType, mediaId: item.id, watchlist: false))
        case .favorites:
            guard let accountId = session.accountId else { throw TMDBError.invalidResponse }
            let _: StatusResponse = try await client.post(
                endpoint: .markFavorite(accountId: accountId, sessionId: session.sessionId),
                body: FavoriteRequest(mediaType: mediaType, mediaId: item.id, favorite: false))
        case .custom(let listID):
            let _: StatusResponse = try await client.delete(
                endpoint: .v4RemoveItems(listId: listID),
                body: V4UpdateItemsRequest(items: [V4ListItemRequest(mediaType: mediaType, mediaId: item.id)]))
        }
        await client.invalidateUserCache()
    }
}

/// Paged Watchlist or Favorites, for one kind of title or both interleaved.
enum AccountListFeed {
    @MainActor static func results(listType: AccountListType, filter: ListFilter, oldestFirst: Bool,
                                   accountId: Int, sessionId: String,
                                   client: any TMDBClient = TMDBService.shared) -> PagedResults<TMDBListItem> {
        PagedResults(key: { AnyHashable($0.listKey) }) { page in
            try await fetchPage(page, listType: listType, filter: filter, oldestFirst: oldestFirst,
                                accountId: accountId, sessionId: sessionId, client: client)
        }
    }

    static func fetchPage(_ page: Int, listType: AccountListType, filter: ListFilter, oldestFirst: Bool,
                          accountId: Int, sessionId: String, client: any TMDBClient) async throws -> PagedResults<TMDBListItem>.Page {
        let movies: TMDBEndpoint = listType == .favorites
            ? .accountFavoriteMovies(accountId: accountId, sessionId: sessionId, oldestFirst: oldestFirst)
            : .accountWatchlistMovies(accountId: accountId, sessionId: sessionId, oldestFirst: oldestFirst)
        let shows: TMDBEndpoint = listType == .favorites
            ? .accountFavoriteTV(accountId: accountId, sessionId: sessionId, oldestFirst: oldestFirst)
            : .accountWatchlistTV(accountId: accountId, sessionId: sessionId, oldestFirst: oldestFirst)

        func movieItems() async throws -> ([TMDBListItem], Int) {
            let response: TMDBResponse<Movie> = try await client.fetch(movies.page(page))
            return (response.results.map(TMDBListItem.init(movie:)), response.totalPages)
        }
        func showItems() async throws -> ([TMDBListItem], Int) {
            let response: TMDBResponse<TVShow> = try await client.fetch(shows.page(page))
            return (response.results.map(TMDBListItem.init(show:)), response.totalPages)
        }

        switch filter {
        case .movies:
            let (items, pages) = try await movieItems()
            return .init(items: items, totalPages: pages)
        case .tv:
            let (items, pages) = try await showItems()
            return .init(items: items, totalPages: pages)
        case .all:
            async let movieResult = movieItems()
            async let showResult = showItems()
            let ((movieList, moviePages), (showList, showPages)) = try await (movieResult, showResult)
            return .init(items: ListsViewModel.interleave(movieList, showList), totalPages: max(moviePages, showPages))
        }
    }
}

extension TMDBListItem {
    init(movie: Movie) {
        self.init(id: movie.id, mediaType: "movie", title: movie.title, name: nil, posterPath: movie.posterPath,
                  backdropPath: movie.backdropPath, voteAverage: movie.voteAverage, overview: movie.overview,
                  releaseDate: movie.releaseDate, firstAirDate: nil)
    }

    init(show: TVShow) {
        self.init(id: show.id, mediaType: "tv", title: nil, name: show.name, posterPath: show.posterPath,
                  backdropPath: show.backdropPath, voteAverage: show.voteAverage, overview: show.overview,
                  releaseDate: nil, firstAirDate: show.firstAirDate)
    }
}
