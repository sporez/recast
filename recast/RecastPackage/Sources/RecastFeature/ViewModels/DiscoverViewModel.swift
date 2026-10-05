import Foundation
import SwiftUI
import Combine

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
class DiscoverViewModel: ObservableObject {
    @Published var sections: [DiscoverSection] = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    struct DiscoverSection: Identifiable, Sendable {
        let id: String
        let title: String
        let items: [any MediaItem]
        let endpoint: TMDBEndpoint?  // nil for mixed/custom lists
        let type: MediaType
        let showRating: Bool
        let showSubtitle: Bool
    }

    /// Load discover data
    /// - Parameter bypassCache: If true, fetches fresh data from API (use for pull-to-refresh)
    func loadData(bypassCache: Bool = false) async {
        // Only show loading spinner if we don't have cached sections
        if sections.isEmpty {
            isLoading = true
        }
        errorMessage = nil

        let settings = DiscoverSettings.load()
        let enabledLists = settings.enabledLists()

        // First fetch custom list metadata if user is authenticated
        var customListsMetadata: [TMDBList] = []
        if let v4AccountId = AuthManager.shared.v4AccountId {
            do {
                let response: TMDBListResponse = try await TMDBService.shared.fetch(.v4AccountLists(accountId: v4AccountId), bypassCache: bypassCache)
                customListsMetadata = response.results
            } catch {
                Log.data.error("Failed to fetch custom lists metadata: \(error.localizedDescription)")
            }
        }

        // Fetch all sections in parallel using TaskGroup
        let fetchedSections = await withTaskGroup(of: DiscoverSection?.self) { group in
            // Fetch standard lists
            for listDef in enabledLists {
                group.addTask {
                    await self.fetchSection(for: listDef, settings: settings, bypassCache: bypassCache)
                }
            }

            // Fetch enabled custom lists
            for customListId in settings.enabledCustomListIds {
                if let listMeta = customListsMetadata.first(where: { $0.id == customListId }) {
                    group.addTask {
                        await self.fetchCustomListSection(listId: customListId, listName: listMeta.name, settings: settings, bypassCache: bypassCache)
                    }
                }
            }

            var results: [DiscoverSection] = []
            for await section in group {
                if let section = section {
                    results.append(section)
                }
            }
            return results
        }

        // Sort results according to unified orderedListIds
        var sortedSections: [DiscoverSection] = []

        for listId in settings.orderedListIds {
            if let section = fetchedSections.first(where: { $0.id == listId }) {
                sortedSections.append(section)
            }
        }

        self.sections = sortedSections
        isLoading = false
    }

    private func fetchSection(for listDef: DiscoverListDefinition, settings: DiscoverSettings, bypassCache: Bool) async -> DiscoverSection? {
        do {
            switch listDef.type {
            case .tv:
                let endpoint = mapToEndpoint(listDef.endpointName, listId: listDef.id, settings: settings)
                guard let endpoint = endpoint else { return nil }
                let response: TMDBResponse<TVShow> = try await TMDBService.shared.fetch(endpoint, bypassCache: bypassCache)
                // Filter out items without poster images
                let filteredResults = response.results.filter { $0.posterPath != nil && !$0.posterPath!.isEmpty }
                return DiscoverSection(
                    id: listDef.id,
                    title: listDef.title,
                    items: filteredResults,
                    endpoint: endpoint,
                    type: .tv,
                    showRating: settings.showTVRatings,
                    showSubtitle: settings.showTVDates
                )
            case .movie:
                let endpoint = mapToEndpoint(listDef.endpointName, listId: listDef.id, settings: settings)
                guard let endpoint = endpoint else { return nil }
                let response: TMDBResponse<Movie> = try await TMDBService.shared.fetch(endpoint, bypassCache: bypassCache)
                // Filter out items without poster images
                let filteredResults = response.results.filter { $0.posterPath != nil && !$0.posterPath!.isEmpty }
                return DiscoverSection(
                    id: listDef.id,
                    title: listDef.title,
                    items: filteredResults,
                    endpoint: endpoint,
                    type: .movie,
                    showRating: settings.showMovieRatings,
                    showSubtitle: settings.showMovieDates
                )
            case .mixed:
                // Handle combined account lists (favorites, watchlist)
                return await fetchMixedSection(for: listDef, settings: settings, bypassCache: bypassCache)
            case .person:
                // Person type not supported for discover lists
                return nil
            }
        } catch {
            Log.data.error("Failed to fetch section \(listDef.title): \(error.localizedDescription)")
            return nil
        }
    }

    private func fetchMixedSection(for listDef: DiscoverListDefinition, settings: DiscoverSettings, bypassCache: Bool) async -> DiscoverSection? {
        // Requires authentication
        guard let sessionId = AuthManager.shared.sessionId,
              let accountId = AuthManager.shared.currentUser?.id else {
            return nil
        }

        do {
            var mixedItems: [MixedMediaItem] = []

            switch listDef.endpointName {
            case "accountFavorites":
                async let moviesResponse: TMDBResponse<Movie> = TMDBService.shared.fetch(.accountFavoriteMovies(accountId: accountId, sessionId: sessionId), bypassCache: bypassCache)
                async let tvResponse: TMDBResponse<TVShow> = TMDBService.shared.fetch(.accountFavoriteTV(accountId: accountId, sessionId: sessionId), bypassCache: bypassCache)

                let (movies, tv) = try await (moviesResponse, tvResponse)
                mixedItems = movies.results.map { MixedMediaItem(from: $0) } + tv.results.map { MixedMediaItem(from: $0) }

            case "accountWatchlist":
                async let moviesResponse: TMDBResponse<Movie> = TMDBService.shared.fetch(.accountWatchlistMovies(accountId: accountId, sessionId: sessionId), bypassCache: bypassCache)
                async let tvResponse: TMDBResponse<TVShow> = TMDBService.shared.fetch(.accountWatchlistTV(accountId: accountId, sessionId: sessionId), bypassCache: bypassCache)

                let (movies, tv) = try await (moviesResponse, tvResponse)
                mixedItems = movies.results.map { MixedMediaItem(from: $0) } + tv.results.map { MixedMediaItem(from: $0) }

            default:
                return nil
            }

            // Filter out items without poster images and sort by ID (most recent first)
            let filteredItems = mixedItems
                .filter { $0.posterPath != nil && !$0.posterPath!.isEmpty }
                .sorted { $0.id > $1.id }

            // Don't show empty sections
            guard !filteredItems.isEmpty else { return nil }

            // For mixed sections, show dates if either movie or TV dates are enabled
            let showDates = settings.showMovieDates || settings.showTVDates
            let showRatings = settings.showMovieRatings || settings.showTVRatings

            return DiscoverSection(
                id: listDef.id,
                title: listDef.title,
                items: filteredItems,
                endpoint: nil,
                type: .mixed,
                showRating: showRatings,
                showSubtitle: showDates
            )
        } catch {
            Log.data.error("Failed to fetch mixed section \(listDef.title): \(error.localizedDescription)")
            return nil
        }
    }

    private func fetchCustomListSection(listId: Int, listName: String, settings: DiscoverSettings, bypassCache: Bool) async -> DiscoverSection? {
        do {
            let response: TMDBListDetail = try await TMDBService.shared.fetch(.v4ListDetails(listId: listId), bypassCache: bypassCache)

            let mixedItems = response.results.map { MixedMediaItem(from: $0) }

            // Filter out items without poster images
            let filteredItems = mixedItems.filter { $0.posterPath != nil && !$0.posterPath!.isEmpty }

            // Don't show empty sections
            guard !filteredItems.isEmpty else { return nil }

            // For mixed sections, show dates if either movie or TV dates are enabled
            let showDates = settings.showMovieDates || settings.showTVDates
            let showRatings = settings.showMovieRatings || settings.showTVRatings

            return DiscoverSection(
                id: "custom-\(listId)",
                title: listName,
                items: filteredItems,
                endpoint: nil,
                type: .mixed,
                showRating: showRatings,
                showSubtitle: showDates
            )
        } catch {
            Log.data.error("Failed to fetch custom list \(listName): \(error.localizedDescription)")
            return nil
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
            return .popularMovies
        }
    }
}
