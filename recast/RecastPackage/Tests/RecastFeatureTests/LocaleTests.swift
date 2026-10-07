import Foundation
import Testing
@testable import RecastFeature

@Suite("Language and region")
struct LocaleTests {
    @Test("TMDB gets language-REGION without a script")
    func tagFormat() {
        #expect(TMDBLocale.tag(for: Locale(identifier: "en-US")) == "en-US")
        #expect(TMDBLocale.tag(for: Locale(identifier: "zh-Hans-CN")) == "zh-CN")
        #expect(TMDBLocale.tag(for: Locale(identifier: "fr"), fallbackRegion: "CA") == "fr-CA")
        #expect(TMDBLocale.tag(for: Locale(identifier: "de")) == "de")
    }

    @Test func englishDetection() {
        #expect(TMDBLocale.isEnglish("en-GB"))
        #expect(!TMDBLocale.isEnglish("fr-FR"))
    }

    @Test("Content requests carry the language; release-date lists also carry the region")
    func queryItems() {
        func names(_ endpoint: TMDBEndpoint) -> [String: String] {
            Dictionary(uniqueKeysWithValues: endpoint.localeQueryItems(language: "fr-FR", region: "FR").map { ($0.name, $0.value ?? "") })
        }
        #expect(names(.nowPlayingMovies) == ["language": "fr-FR", "region": "FR"])
        #expect(names(.paged(.upcomingMovies, page: 2)) == ["language": "fr-FR", "region": "FR"])
        #expect(names(.movieDetails(1)) == ["language": "fr-FR"])
        #expect(names(.trendingTV) == ["language": "fr-FR"])
        #expect(names(.movieDetailsInEnglish(1)) == ["language": "en-US"])
        #expect(names(.accountWatchlistMovies(accountId: 1, sessionId: "s")).isEmpty)
        #expect(names(.v4ListDetails(listId: 1)).isEmpty)
        #expect(names(.configuration).isEmpty)
        #expect(names(.personDetails(1)).isEmpty)
    }

    @Test("Cached responses are kept apart by language")
    func cacheKeyIncludesLanguage() {
        let key = CacheService.cacheKey(for: .movieDetails(1))
        #expect(key.contains("language=\(TMDBLocale.language)"))
    }

    @Test("The local theatrical date wins over TMDB's primary date")
    func localReleaseDate() throws {
        let json = #"{"results": [{"iso_3166_1": "GB", "release_dates": [{"certification": "12A", "release_date": "2017-10-24T00:00:00.000Z", "type": 3}]}, {"iso_3166_1": "US", "release_dates": [{"certification": "PG-13", "release_date": "2017-11-03T00:00:00.000Z", "type": 3}]}]}"#
        let response = try JSONDecoder().decode(ReleaseDatesResponse.self, from: Data(json.utf8))
        #expect(response.localReleaseDate(for: "GB") == "2017-10-24")
        #expect(response.localReleaseDate(for: "US") == "2017-11-03")
        #expect(response.localReleaseDate(for: "FR") == nil)
    }
}

@MainActor
@Suite("English overview fallback")
struct OverviewFallbackTests {
    @Test("A missing overview is filled in from English")
    func fillsInFromEnglish() async {
        let client = StubTMDBClient { _, endpoint in
            if case .movieDetailsInEnglish = endpoint { return #"{"id": 1, "title": "Main", "overview": "In English."}"# }
            return #"{"id": 1, "title": "Principal", "overview": ""}"#
        }
        let viewModel = MovieDetailViewModel(id: 1, client: client, language: "fr-FR")
        await viewModel.load()
        #expect(viewModel.movie?.title == "Principal")
        #expect(viewModel.overview == "In English.")
    }

    @Test("No extra request when the overview is there or the language is English")
    func skipsWhenNotNeeded() async {
        let localized = StubTMDBClient { _, _ in #"{"id": 5, "name": "Série", "overview": "En français."}"# }
        let tv = TVDetailViewModel(id: 5, client: localized, language: "fr-FR")
        await tv.load()
        #expect(localized.calls("GET").count == 1)
        #expect(tv.overview == "En français.")

        let english = StubTMDBClient { _, _ in #"{"id": 1, "title": "Main", "overview": ""}"# }
        let movie = MovieDetailViewModel(id: 1, client: english, language: "en-US")
        await movie.load()
        #expect(english.calls("GET").count == 1)
        #expect(movie.overview.isEmpty)
    }

    @Test("Movie pages use the local release date")
    func usesLocalDate() async {
        let json = #"{"id": 1, "title": "Main", "release_date": "2017-11-03", "release_dates": {"results": [{"iso_3166_1": "GB", "release_dates": [{"release_date": "2017-10-24T00:00:00.000Z", "type": 3}]}]}}"#
        let viewModel = MovieDetailViewModel(id: 1, client: StubTMDBClient { _, _ in json }, language: "en-GB", region: "GB")
        await viewModel.load()
        #expect(viewModel.releaseDate == "2017-10-24")
    }
}
