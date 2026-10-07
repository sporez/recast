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
    /// Certification for the device's region, e.g. "PG-13"
    private(set) var certification: String?
    /// Release dates by country, for the local release date (7.3)
    private(set) var releaseDates: ReleaseDatesResponse?
    private(set) var isLoading = false
    private(set) var loadError: String?
    let account: MediaAccountModel

    /// Filled in from English when the user's language has no overview
    private(set) var fallbackOverview: String?
    /// The theatrical date in the user's country, when it differs from TMDB's primary date
    private(set) var localReleaseDate: String?

    @ObservationIgnored private let client: any TMDBClient
    @ObservationIgnored private let language: String
    @ObservationIgnored private let region: String

    init(id: Int, client: any TMDBClient = TMDBService.shared,
         language: String = TMDBLocale.language, region: String = TMDBLocale.region) {
        self.id = id
        self.client = client
        self.language = language
        self.region = region
        self.account = MediaAccountModel(mediaId: id, mediaType: .movie, client: client)
    }

    var bestTrailer: Video? {
        videos.first
    }

    /// The overview in the user's language, or in English when there isn't one.
    var overview: String {
        if let overview = movie?.overview, !overview.isEmpty { return overview }
        return fallbackOverview ?? ""
    }

    /// The release date to show: the local theatrical date when known.
    var releaseDate: String? {
        localReleaseDate ?? movie?.releaseDate
    }

    /// TMDB's recommendations (based on what people watch together), or similar titles
    /// when there are none.
    var moreLikeThis: [Movie] {
        recommendations.isEmpty ? similar : recommendations
    }

    /// The paged list behind More Like This, for its See All screen.
    var moreLikeThisEndpoint: TMDBEndpoint {
        recommendations.isEmpty ? .similarMovies(id) : .movieRecommendations(id)
    }

    /// Videos for the gallery, without the one the Watch Trailer button already plays.
    var galleryVideos: [Video] {
        Array(videos.dropFirst())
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
            releaseDates = bundle.releaseDates
            certification = bundle.releaseDates?.certification(for: region)
            localReleaseDate = bundle.releaseDates?.localReleaseDate(for: region)
            if bundle.movie.overview.isEmpty && !TMDBLocale.isEnglish(language) {
                let english: Movie? = try? await client.fetch(.movieDetailsInEnglish(id))
                fallbackOverview = english?.overview
            }
        } catch {
            if !error.isCancellation {
                loadError = error.localizedDescription
            }
        }
    }
}
