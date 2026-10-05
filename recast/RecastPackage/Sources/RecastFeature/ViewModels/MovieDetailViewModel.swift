import Foundation
import Observation

@MainActor
@Observable
final class MovieDetailViewModel {
    let id: Int
    private(set) var movie: Movie?
    private(set) var cast: [CastMember] = []
    private(set) var crew: [CrewMember] = []
    private(set) var videos: [Video] = []
    private(set) var similar: [Movie] = []
    private(set) var isLoading = false
    private(set) var loadError: String?
    let account: MediaAccountModel

    @ObservationIgnored private let client: any TMDBClient

    init(id: Int, client: any TMDBClient = TMDBService.shared) {
        self.id = id
        self.client = client
        self.account = MediaAccountModel(mediaId: id, mediaType: .movie, client: client)
    }

    var bestTrailer: Video? {
        videos.first
    }

    /// Loads details once; account state refreshes on every call (e.g. returning to the screen).
    func load() async {
        if movie == nil {
            await loadDetails()
        }
        if movie != nil {
            await account.load()
        }
    }

    private func loadDetails() async {
        isLoading = true
        loadError = nil
        defer { isLoading = false }

        // Only the details are required; the other sections are dropped if they fail
        async let detailsResponse: Movie = client.fetch(.movieDetails(id))
        async let creditsResponse: Credits? = try? client.fetch(.movieCredits(id))
        async let videosResponse: VideoResponse? = try? client.fetch(.movieVideos(id))
        async let similarResponse: TMDBResponse<Movie>? = try? client.fetch(.similarMovies(id))

        do {
            let details = try await detailsResponse
            let (credits, videoResponse, similarMovies) = await (creditsResponse, videosResponse, similarResponse)
            movie = details
            cast = credits?.cast ?? []
            crew = credits?.crew ?? []
            videos = Video.sortedForDisplay(videoResponse?.results ?? [])
            similar = similarMovies?.results ?? []
        } catch {
            if !error.isCancellation {
                loadError = error.localizedDescription
            }
        }
    }
}
