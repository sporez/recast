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
    private(set) var recommendations: [Movie] = []
    /// Providers for every region, from the same request
    private(set) var watchProviders: WatchProviderResponse?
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

        // One request returns the details and every section (append_to_response); a missing
        // or malformed section just leaves that part of the page out
        do {
            let bundle: MovieDetailsBundle = try await client.fetch(.movieDetails(id))
            movie = bundle.movie
            cast = bundle.credits?.cast ?? []
            crew = bundle.credits?.crew ?? []
            videos = Video.sortedForDisplay(bundle.videos?.results ?? [])
            similar = bundle.similar?.results ?? []
            recommendations = bundle.recommendations?.results ?? []
            watchProviders = bundle.watchProviders
        } catch {
            if !error.isCancellation {
                loadError = error.localizedDescription
            }
        }
    }
}
