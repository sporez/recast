import Foundation
import Observation

// Wrapper to make TMDBListItem conform to MediaItem for mixed lists
struct MixedMediaItem: MediaItem {
    let id: Int
    let titleOrName: String
    let posterPath: String?
    let backdropPath: String?
    let voteAverage: Double
    let overview: String
    let releaseDateOrFirstAirDate: String?
    let mediaType: MediaType

    init(from movie: Movie) {
        self.id = movie.id
        self.titleOrName = movie.title
        self.posterPath = movie.posterPath
        self.backdropPath = movie.backdropPath
        self.voteAverage = movie.voteAverage
        self.overview = movie.overview
        self.releaseDateOrFirstAirDate = movie.releaseDate
        self.mediaType = .movie
    }

    init(from tvShow: TVShow) {
        self.id = tvShow.id
        self.titleOrName = tvShow.name
        self.posterPath = tvShow.posterPath
        self.backdropPath = tvShow.backdropPath
        self.voteAverage = tvShow.voteAverage
        self.overview = tvShow.overview
        self.releaseDateOrFirstAirDate = tvShow.firstAirDate
        self.mediaType = .tv
    }

    init(from listItem: TMDBListItem) {
        self.id = listItem.id
        self.titleOrName = listItem.titleOrName
        self.posterPath = listItem.posterPath
        self.backdropPath = listItem.backdropPath
        self.voteAverage = listItem.voteAverage ?? 0
        self.overview = listItem.overview ?? ""
        self.releaseDateOrFirstAirDate = listItem.releaseDate ?? listItem.firstAirDate
        self.mediaType = listItem.mediaType == "tv" ? .tv : .movie
    }
}

@MainActor
@Observable
final class DiscoverViewModel {
    private(set) var sections: [DiscoverSection] = []
    private(set) var isLoading = false
    /// Set when sections failed to load; existing content stays visible when possible
    private(set) var errorMessage: String?
    /// The last load failed because TMDB rejected (or is missing) the API key
    private(set) var credentialProblem = false

    struct DiscoverSection: Identifiable, Sendable {
        let id: String
        let title: String
        let items: [any MediaItem]
        let endpoint: TMDBEndpoint?  // nil for mixed/custom lists
        let type: MediaType
        let showRating: Bool
        let showSubtitle: Bool
    }

    private enum SectionOutcome {
        case loaded(DiscoverSection)
        case empty
        case failed(Error)
    }

    @ObservationIgnored private let client: any TMDBClient
    @ObservationIgnored private let loadSettings: @MainActor () -> DiscoverSettings
    @ObservationIgnored private let sessionProvider: @MainActor () -> AccountSession?
    @ObservationIgnored private var loadTask: Task<Void, Never>?
    @ObservationIgnored private var settingsReloadTask: Task<Void, Never>?

    init(client: any TMDBClient = TMDBService.shared,
         loadSettings: @escaping @MainActor () -> DiscoverSettings = { SettingsStore.shared.discover },
         sessionProvider: @escaping @MainActor () -> AccountSession? = { AccountSession.current }) {
        self.client = client
        self.loadSettings = loadSettings
        self.sessionProvider = sessionProvider
    }

    /// Load discover data. Starting a new load cancels any load already in progress,
    /// so an older, slower response can't overwrite a newer one.
    /// - Parameter bypassCache: If true, fetches fresh data from API (use for pull-to-refresh)
    func loadData(bypassCache: Bool = false) async {
        loadTask?.cancel()
        let task = Task { await performLoad(bypassCache: bypassCache) }
        loadTask = task
        await withTaskCancellationHandler {
            await task.value
        } onCancel: {
            task.cancel()
        }
    }

    /// Settings change on every toggle; coalesce bursts into a single reload.
    func settingsDidChange() {
        settingsReloadTask?.cancel()
        settingsReloadTask = Task {
            try? await Task.sleep(for: .milliseconds(300))
            guard !Task.isCancelled else { return }
            await loadData()
        }
    }

    private func performLoad(bypassCache: Bool) async {
        // Only show the full-screen spinner if there's nothing to show yet
        if sections.isEmpty {
            isLoading = true
        }
        defer {
            if !Task.isCancelled {
                isLoading = false
            }
        }

        let settings = loadSettings()
        let session = sessionProvider()
        var firstError: Error?

        // Custom list names are only needed if any custom list is enabled
        var customListsMetadata: [TMDBList] = []
        if let v4AccountId = session?.v4AccountId, !settings.enabledCustomListIds.isEmpty {
            do {
                let response: TMDBListResponse = try await client.fetch(.v4AccountLists(accountId: v4AccountId), bypassCache: bypassCache)
                customListsMetadata = response.results
            } catch {
                Log.data.error("Failed to fetch custom lists metadata: \(error.localizedDescription)")
                firstError = error
            }
        }

        let outcomes = await withTaskGroup(of: (String, SectionOutcome).self) { group in
            for listDef in settings.enabledLists() {
                group.addTask {
                    (listDef.id, await self.fetchSection(for: listDef, settings: settings, session: session, bypassCache: bypassCache))
                }
            }

            for customListId in settings.enabledCustomListIds {
                if let listMeta = customListsMetadata.first(where: { $0.id == customListId }) {
                    group.addTask {
                        ("custom-\(customListId)", await self.fetchCustomListSection(listId: customListId, listName: listMeta.name, settings: settings, bypassCache: bypassCache))
                    }
                }
            }

            var results: [String: SectionOutcome] = [:]
            for await (id, outcome) in group {
                results[id] = outcome
            }
            return results
        }

        guard !Task.isCancelled else { return }

        // Sort by the user's order; keep the previous copy of any section that failed to refresh
        let previousSections = Dictionary(sections.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        var sortedSections: [DiscoverSection] = []
        var loadedCount = 0
        var failedCount = 0
        for listId in settings.orderedListIds {
            switch outcomes[listId] {
            case .loaded(let section):
                sortedSections.append(section)
                loadedCount += 1
            case .failed(let error):
                failedCount += 1
                firstError = firstError ?? error
                if let previous = previousSections[listId] {
                    sortedSections.append(previous)
                }
            case .empty, nil:
                break
            }
        }

        sections = sortedSections
        credentialProblem = (failedCount > 0 || loadedCount == 0) && firstError?.isCredentialProblem == true
        if failedCount > 0 || (loadedCount == 0 && firstError != nil) {
            errorMessage = sortedSections.isEmpty
                ? (firstError?.localizedDescription ?? "Couldn't load Discover.")
                : "Some lists couldn't be refreshed."
        } else {
            errorMessage = nil
        }
    }

    private func fetchSection(for listDef: DiscoverListDefinition, settings: DiscoverSettings, session: AccountSession?, bypassCache: Bool) async -> SectionOutcome {
        do {
            switch listDef.type {
            case .tv:
                let endpoint = mapToEndpoint(listDef.endpointName, listId: listDef.id, settings: settings)
                guard let endpoint = endpoint else { return .empty }
                let response: TMDBResponse<TVShow> = try await client.fetch(endpoint, bypassCache: bypassCache)
                // Filter out items without poster images
                let filteredResults = response.results.filter { $0.posterPath?.isEmpty == false }
                return .loaded(DiscoverSection(
                    id: listDef.id,
                    title: listDef.title,
                    items: filteredResults,
                    endpoint: endpoint,
                    type: .tv,
                    showRating: settings.showTVRatings,
                    showSubtitle: settings.showTVDates
                ))
            case .movie:
                let endpoint = mapToEndpoint(listDef.endpointName, listId: listDef.id, settings: settings)
                guard let endpoint = endpoint else { return .empty }
                let response: TMDBResponse<Movie> = try await client.fetch(endpoint, bypassCache: bypassCache)
                // Filter out items without poster images
                let filteredResults = response.results.filter { $0.posterPath?.isEmpty == false }
                return .loaded(DiscoverSection(
                    id: listDef.id,
                    title: listDef.title,
                    items: filteredResults,
                    endpoint: endpoint,
                    type: .movie,
                    showRating: settings.showMovieRatings,
                    showSubtitle: settings.showMovieDates
                ))
            case .mixed:
                // Handle combined account lists (favorites, watchlist)
                return await fetchMixedSection(for: listDef, settings: settings, session: session, bypassCache: bypassCache)
            case .person:
                // Person type not supported for discover lists
                return .empty
            }
        } catch {
            Log.data.error("Failed to fetch section \(listDef.title): \(error.localizedDescription)")
            return .failed(error)
        }
    }

    private func fetchMixedSection(for listDef: DiscoverListDefinition, settings: DiscoverSettings, session: AccountSession?, bypassCache: Bool) async -> SectionOutcome {
        // Requires authentication
        guard let sessionId = session?.sessionId,
              let accountId = session?.accountId else {
            return .empty
        }

        do {
            var mixedItems: [MixedMediaItem] = []

            switch listDef.endpointName {
            case "accountFavorites":
                async let moviesResponse: TMDBResponse<Movie> = client.fetch(.accountFavoriteMovies(accountId: accountId, sessionId: sessionId), bypassCache: bypassCache)
                async let tvResponse: TMDBResponse<TVShow> = client.fetch(.accountFavoriteTV(accountId: accountId, sessionId: sessionId), bypassCache: bypassCache)

                let (movies, tv) = try await (moviesResponse, tvResponse)
                mixedItems = movies.results.map { MixedMediaItem(from: $0) } + tv.results.map { MixedMediaItem(from: $0) }

            case "accountWatchlist":
                async let moviesResponse: TMDBResponse<Movie> = client.fetch(.accountWatchlistMovies(accountId: accountId, sessionId: sessionId), bypassCache: bypassCache)
                async let tvResponse: TMDBResponse<TVShow> = client.fetch(.accountWatchlistTV(accountId: accountId, sessionId: sessionId), bypassCache: bypassCache)

                let (movies, tv) = try await (moviesResponse, tvResponse)
                mixedItems = movies.results.map { MixedMediaItem(from: $0) } + tv.results.map { MixedMediaItem(from: $0) }

            default:
                return .empty
            }

            // Filter out items without poster images and sort by ID (most recent first)
            let filteredItems = mixedItems
                .filter { $0.posterPath?.isEmpty == false }
                .sorted { $0.id > $1.id }

            // Don't show empty sections
            guard !filteredItems.isEmpty else { return .empty }

            // For mixed sections, show dates if either movie or TV dates are enabled
            let showDates = settings.showMovieDates || settings.showTVDates
            let showRatings = settings.showMovieRatings || settings.showTVRatings

            return .loaded(DiscoverSection(
                id: listDef.id,
                title: listDef.title,
                items: filteredItems,
                endpoint: nil,
                type: .mixed,
                showRating: showRatings,
                showSubtitle: showDates
            ))
        } catch {
            Log.data.error("Failed to fetch mixed section \(listDef.title): \(error.localizedDescription)")
            return .failed(error)
        }
    }

    private func fetchCustomListSection(listId: Int, listName: String, settings: DiscoverSettings, bypassCache: Bool) async -> SectionOutcome {
        do {
            let response: TMDBListDetail = try await client.fetch(.v4ListDetails(listId: listId), bypassCache: bypassCache)

            let mixedItems = response.results.map { MixedMediaItem(from: $0) }

            // Filter out items without poster images
            let filteredItems = mixedItems.filter { $0.posterPath?.isEmpty == false }

            // Don't show empty sections
            guard !filteredItems.isEmpty else { return .empty }

            // For mixed sections, show dates if either movie or TV dates are enabled
            let showDates = settings.showMovieDates || settings.showTVDates
            let showRatings = settings.showMovieRatings || settings.showTVRatings

            return .loaded(DiscoverSection(
                id: "custom-\(listId)",
                title: listName,
                items: filteredItems,
                endpoint: nil,
                type: .mixed,
                showRating: showRatings,
                showSubtitle: showDates
            ))
        } catch {
            Log.data.error("Failed to fetch custom list \(listName): \(error.localizedDescription)")
            return .failed(error)
        }
    }

    private func mapToEndpoint(_ endpointName: String, listId: String, settings: DiscoverSettings) -> TMDBEndpoint? {
        switch endpointName {
        case "popularTV":
            return .popularTV
        case "popularMovies":
            return .popularMovies
        case "onTheAirTV":
            return .onTheAirTV
        case "airingTodayTV":
            return .airingTodayTV
        case "nowPlayingMovies":
            return .nowPlayingMovies
        case "upcomingMovies":
            return .upcomingMovies
        case "trendingMovies":
            return .trendingMovies
        case "trendingTV":
            return .trendingTV
        case "topRatedMovies":
            return .topRatedMovies
        case "topRatedTV":
            return .topRatedTV
        case "discoverMoviesRecent":
            let dateRange = settings.dateRange(for: listId) ?? .past30Days
            let range = dateRange.dateRange
            return .discoverMovies(releaseDateGte: range.gte, releaseDateLte: range.lte, sortBy: "primary_release_date.desc", voteCountGte: 50, popularityGte: nil)
        case "discoverMoviesUpcoming":
            let dateRange = settings.dateRange(for: listId) ?? .next30Days
            let range = dateRange.dateRange
            // Upcoming movies won't have votes yet, so no vote filter
            return .discoverMovies(
                releaseDateGte: range.gte, 
                releaseDateLte: range.lte, 
                sortBy: "popularity.desc", // Sort by popularity for better discovery
                voteCountGte: nil,
                popularityGte: settings.upcomingPopularityThreshold
            )
        case "discoverTVRecent":
            let dateRange = settings.dateRange(for: listId) ?? .past30Days
            let range = dateRange.dateRange
            return .discoverTV(airDateGte: range.gte, airDateLte: range.lte, sortBy: "first_air_date.desc", voteCountGte: 20, popularityGte: nil)
        case "discoverTVUpcoming":
            let dateRange = settings.dateRange(for: listId) ?? .next30Days
            let range = dateRange.dateRange
            // Upcoming shows won't have votes yet, so no vote filter
            return .discoverTV(
                airDateGte: range.gte, 
                airDateLte: range.lte, 
                sortBy: "popularity.desc", // Sort by popularity for better discovery
                voteCountGte: nil,
                popularityGte: settings.upcomingPopularityThreshold
            )
        case "accountFavorites", "accountWatchlist":
            // These are handled by fetchMixedSection
            return nil
        default:
            // A typo or new list definition shouldn't silently show the wrong data
            Log.data.error("No endpoint for discover list \(endpointName, privacy: .public)")
            return nil
        }
    }
}
