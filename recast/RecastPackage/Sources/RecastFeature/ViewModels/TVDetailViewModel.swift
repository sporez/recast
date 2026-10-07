import Foundation
import Observation

@MainActor
@Observable
final class TVDetailViewModel {
    let id: Int
    private(set) var show: TVShow?
    private(set) var cast: [CastMember] = []
    private(set) var crew: [CrewMember] = []
    private(set) var videos: [Video] = []
    private(set) var similar: [TVShow] = []
    private(set) var recommendations: [TVShow] = []
    /// Providers for every region, from the same request
    private(set) var watchProviders: WatchProviderResponse?
    /// Content rating for the device's region, e.g. "TV-14"
    private(set) var contentRating: String?
    private(set) var isLoading = false
    private(set) var loadError: String?
    let account: MediaAccountModel

    @ObservationIgnored private let client: any TMDBClient

    init(id: Int, client: any TMDBClient = TMDBService.shared) {
        self.id = id
        self.client = client
        self.account = MediaAccountModel(mediaId: id, mediaType: .tv, client: client)
    }

    var bestTrailer: Video? {
        videos.first
    }

    /// TMDB's recommendations (based on what people watch together), or similar titles
    /// when there are none.
    var moreLikeThis: [TVShow] {
        recommendations.isEmpty ? similar : recommendations
    }

    /// The paged list behind More Like This, for its See All screen.
    var moreLikeThisEndpoint: TMDBEndpoint {
        recommendations.isEmpty ? .similarTV(id) : .tvRecommendations(id)
    }

    /// Videos for the gallery, without the one the Watch Trailer button already plays.
    var galleryVideos: [Video] {
        Array(videos.dropFirst())
    }

    /// Loads details once; account state refreshes on every call (e.g. returning to the screen).
    func load() async {
        if show == nil {
            await loadDetails()
        }
        if show != nil {
            await account.load()
        }
    }

    private func loadDetails() async {
        isLoading = true
        loadError = nil
        defer { isLoading = false }

        // One request returns the details and every section (append_to_response); a missing
        // or malformed section just leaves that part of the page out
        do {
            let bundle: TVDetailsBundle = try await client.fetch(.tvDetails(id))
            var details = bundle.show
            details.imdbId = bundle.externalIds?.imdbId
            show = details
            cast = bundle.credits?.cast ?? []
            crew = bundle.credits?.crew ?? []
            videos = Video.sortedForDisplay(bundle.videos?.results ?? [])
            similar = bundle.similar?.results ?? []
            recommendations = bundle.recommendations?.results ?? []
            watchProviders = bundle.watchProviders
            contentRating = bundle.contentRatings?.rating(for: WatchProvidersViewModel.currentRegion)
        } catch {
            if !error.isCancellation {
                loadError = error.localizedDescription
            }
        }
    }
}
