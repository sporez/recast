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

        // Only the details are required; the other sections are dropped if they fail
        async let detailsResponse: TVShow = client.fetch(.tvDetails(id))
        async let creditsResponse: Credits? = try? client.fetch(.tvAggregateCredits(id))
        async let videosResponse: VideoResponse? = try? client.fetch(.tvVideos(id))
        async let similarResponse: TMDBResponse<TVShow>? = try? client.fetch(.similarTV(id))
        async let externalIdsResponse: ExternalIds? = try? client.fetch(.tvExternalIds(id))

        do {
            var details = try await detailsResponse
            let (credits, videoResponse, similarShows, externalIds) =
                await (creditsResponse, videosResponse, similarResponse, externalIdsResponse)
            details.imdbId = externalIds?.imdbId
            show = details
            cast = credits?.cast ?? []
            crew = credits?.crew ?? []
            videos = Video.sortedForDisplay(videoResponse?.results ?? [])
            similar = similarShows?.results ?? []
        } catch {
            if !error.isCancellation {
                loadError = error.localizedDescription
            }
        }
    }
}
