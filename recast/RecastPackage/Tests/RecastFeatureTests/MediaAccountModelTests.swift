import Foundation
import Synchronization
import Testing
@testable import RecastFeature

@MainActor
@Suite("MediaAccountModel")
struct MediaAccountModelTests {
    let session = AccountSession(sessionId: "s", accountId: 7, v4AccountId: "v4")

    private func makeModel(_ client: StubTMDBClient, signedIn: Bool = true) -> MediaAccountModel {
        let session = signedIn ? self.session : nil
        return MediaAccountModel(mediaId: 42, mediaType: .movie, client: client, sessionProvider: { session })
    }

    @Test func favoriteSuccessUpdatesStateAndInvalidatesCache() async {
        let client = StubTMDBClient { _, _ in JSON.ok }
        let model = makeModel(client)

        await model.toggleFavorite()

        #expect(model.isFavorite)
        #expect(model.successMessage == "Added to Favorites")
        #expect(client.invalidations == 1)
    }

    @Test func favoriteFailureRollsBackAndReportsError() async {
        let client = StubTMDBClient { _, _ in throw StubError() }
        let model = makeModel(client)

        await model.toggleFavorite()

        #expect(!model.isFavorite)
        #expect(model.errorMessage?.contains("Couldn't update Favorites") == true)
        #expect(client.invalidations == 0)
    }

    @Test func rapidTapsSendOneRequest() async {
        let client = StubTMDBClient { _, _ in
            try await Task.sleep(for: .milliseconds(50))
            return JSON.ok
        }
        let model = makeModel(client)

        async let first: Void = model.toggleWatchlist()
        async let second: Void = model.toggleWatchlist()
        _ = await (first, second)

        #expect(client.calls("POST").count == 1)
        #expect(model.isWatchlist)
        #expect(!model.isPending(.watchlist))
    }

    @Test func signedOutLoadClearsState() async {
        let client = StubTMDBClient { _, _ in JSON.ok }
        let model = makeModel(client, signedIn: false)
        await model.load()
        #expect(!model.isInAnyList)
        #expect(client.calls.isEmpty)
    }

    @Test func loadReadsStatesListsAndMembership() async {
        let client = StubTMDBClient { _, endpoint in
            switch endpoint {
            case .accountStatesMovie:
                return #"{"id": 42, "favorite": true, "rated": {"value": 9}, "watchlist": false}"#
            case .v4AccountLists:
                return JSON.page([#"{"id": 1, "name": "One"}"#, #"{"id": 2, "name": "Two"}"#])
            case .accountLists:
                return JSON.page([#"{"id": 2, "name": "Two", "item_count": 1, "list_type": "movie"}"#,
                                  #"{"id": 3, "name": "Three", "item_count": 0, "list_type": "movie"}"#])
            case .v4ListItemStatus(let listId, _, _):
                return #"{"id": \#(listId), "media_id": 42, "media_type": "movie", "success": \#(listId == 2)}"#
            default:
                throw StubError()
            }
        }
        let model = makeModel(client)

        await model.load()

        #expect(model.isFavorite)
        #expect(model.userRating == 9)
        #expect(model.customLists.map(\.id) == [1, 2, 3])
        #expect(model.listsContainingItem == [2])
    }

    @Test func listToggleAddsThenRemoves() async {
        let client = StubTMDBClient { _, _ in JSON.ok }
        let model = makeModel(client)
        let list = TMDBList(id: 5, name: "Weekend", description: "", posterPath: nil, backdropPath: nil,
                            itemCount: 0, averageRating: nil, runtime: nil, isPublic: false)

        await model.toggleListMembership(list)
        #expect(model.isInList(5))
        #expect(model.successMessage == "Added to Weekend")

        await model.toggleListMembership(list)
        #expect(!model.isInList(5))
        #expect(client.calls("DELETE").count == 1)
        #expect(client.invalidations == 2)
    }

    @Test("Without list access, custom lists aren't offered (adding to them would fail)")
    func noListAccessHidesCustomLists() async {
        let client = StubTMDBClient { _, endpoint in
            switch endpoint {
            case .accountLists:
                return JSON.page([#"{"id": 8, "name": "Made on the website", "item_count": 1}"#])
            case .accountStatesMovie:
                return #"{"id": 42, "favorite": false, "rated": false, "watchlist": false}"#
            default:
                return JSON.ok
            }
        }
        let signedInWithoutListAccess = AccountSession(sessionId: "s", accountId: 1, v4AccountId: nil)
        let model = MediaAccountModel(mediaId: 42, mediaType: .movie, client: client, sessionProvider: { signedInWithoutListAccess })

        await model.load()

        #expect(model.customLists.isEmpty)
        #expect(client.calls.allSatisfy { if case .v4ListItemStatus = $0.endpoint { false } else { true } })
    }

    @Test("The watchlist is called Watchlist everywhere")
    func watchlistNaming() async {
        let client = StubTMDBClient { _, _ in JSON.ok }
        let model = makeModel(client)
        await model.toggleWatchlist()
        #expect(model.successMessage == "Added to Watchlist")
        #expect(ListType.watchlist.title == "Watchlist")
        #expect(DiscoverListDefinition.find(byId: "my-watchlist")?.title == "Watchlist")
    }

    @Test("A half-point rating is kept exactly, and rating never deletes")
    func halfPointRatingIsKept() async {
        let client = StubTMDBClient { _, _ in JSON.ok }
        let model = makeModel(client)
        await model.rate(value: 7.5)
        #expect(model.userRating == 7.5)
        await model.rate(value: 7.5)
        #expect(model.userRating == 7.5)
        #expect(client.calls("DELETE").isEmpty)
    }

    @Test func ratingFailureRestoresPreviousRating() async {
        let client = StubTMDBClient { _, _ in throw StubError() }
        let model = makeModel(client)
        await model.rate(value: 8)
        #expect(model.userRating == nil)
        #expect(model.errorMessage != nil)
    }
}

@MainActor
@Suite("Detail loading")
struct DetailViewModelTests {
    @Test("A title page loads in one request with every section")
    func titlePageLoadsInOneRequest() async throws {
        let json = #"""
        {"id": 1, "title": "Main", "vote_average": 7.6, "vote_count": 21000,
         "credits": {"cast": [{"id": 10, "name": "Chris Hemsworth", "character": "Thor"}],
                     "crew": [{"id": 11, "name": "Taika Waititi", "job": "Director", "department": "Directing"}]},
         "videos": {"results": [{"id": "v", "key": "k", "name": "Trailer", "site": "YouTube", "type": "Trailer"}]},
         "recommendations": {"page": 1, "results": [\#(JSON.movie(3))], "total_pages": 1, "total_results": 1},
         "similar": {"page": 1, "results": [\#(JSON.movie(2))], "total_pages": 1, "total_results": 1},
         "watch/providers": {"results": {"US": {"link": "https://x", "flatrate": [{"provider_id": 337, "provider_name": "Disney Plus", "display_priority": 1}]}}}}
        """#
        let client = StubTMDBClient { _, _ in json }
        let viewModel = MovieDetailViewModel(id: 1, client: client, language: "en-US")

        await viewModel.load()

        #expect(client.calls("GET").count == 1)
        #expect(viewModel.movie?.title == "Main")
        #expect(viewModel.cast.map(\.name) == ["Chris Hemsworth"])
        #expect(viewModel.crew.directors.map(\.name) == ["Taika Waititi"])
        #expect(viewModel.videos.map(\.key) == ["k"])
        #expect(viewModel.recommendations.map(\.id) == [3])
        #expect(viewModel.similar.map(\.id) == [2])
        #expect(viewModel.watchProviders?.results["US"]?.flatrate?.first?.providerName == "Disney Plus")
        #expect(viewModel.loadError == nil)
    }

    @Test("A malformed or missing section leaves the rest of the page")
    func malformedSectionDoesntBlockDetails() async {
        let json = #"{"id": 1, "title": "Main", "credits": {"cast": "not a list"}, "similar": {"results": [\#(JSON.movie(2))]}}"#
        let viewModel = MovieDetailViewModel(id: 1, client: StubTMDBClient { _, _ in json })

        await viewModel.load()

        #expect(viewModel.movie?.title == "Main")
        #expect(viewModel.cast.isEmpty)
        #expect(viewModel.similar.map(\.id) == [2])
        #expect(viewModel.loadError == nil)
    }

    @Test("The bundle survives the response cache round trip")
    func bundleRoundTrip() throws {
        let json = #"{"id": 5, "name": "Friends", "aggregate_credits": {"cast": [{"id": 1, "name": "Jennifer Aniston", "total_episode_count": 236, "roles": [{"character": "Rachel Green", "episode_count": 236}]}]}, "external_ids": {"imdb_id": "tt0108778"}}"#
        let bundle = try JSONDecoder().decode(TVDetailsBundle.self, from: Data(json.utf8))
        let decoded = try JSONDecoder().decode(TVDetailsBundle.self, from: JSONEncoder().encode(bundle))
        #expect(decoded.show.name == "Friends")
        #expect(decoded.credits?.cast.first?.episodeCount == 236)
        #expect(decoded.externalIds?.imdbId == "tt0108778")
    }

    @Test func detailFailureShowsErrorAndRetrySucceeds() async {
        let shouldFail = Mutex(true)
        let client = StubTMDBClient { _, endpoint in
            if case .tvDetails = endpoint {
                if shouldFail.withLock({ $0 }) { throw StubError() }
                return #"{"id": 3, "name": "Series", "external_ids": {"imdb_id": "tt123"}}"#
            }
            throw StubError()
        }
        let viewModel = TVDetailViewModel(id: 3, client: client)

        await viewModel.load()
        #expect(viewModel.show == nil)
        #expect(viewModel.loadError == "stub failure")

        shouldFail.withLock { $0 = false }
        await viewModel.load()
        #expect(viewModel.show?.name == "Series")
        #expect(viewModel.show?.imdbId == "tt123")
        #expect(viewModel.loadError == nil)
    }

    @Test("The gallery leaves out the trailer the Watch Trailer button plays")
    func galleryExcludesTrailer() async {
        let json = #"{"id": 1, "title": "Main", "videos": {"results": [{"id": "t", "key": "t", "name": "Official Trailer", "site": "YouTube", "type": "Trailer", "official": true}, {"id": "c", "key": "c", "name": "Clip", "site": "YouTube", "type": "Clip"}]}}"#
        let viewModel = MovieDetailViewModel(id: 1, client: StubTMDBClient { _, _ in json })
        await viewModel.load()
        #expect(viewModel.bestTrailer?.id == "t")
        #expect(viewModel.galleryVideos.map(\.id) == ["c"])
    }

    @Test("More Like This prefers recommendations and falls back to similar titles")
    func moreLikeThis() async {
        let withRecommendations = #"{"id": 1, "title": "Thor: Ragnarok", "recommendations": {"results": [\#(JSON.movie(3))]}, "similar": {"results": [\#(JSON.movie(2))]}}"#
        let viewModel = MovieDetailViewModel(id: 1, client: StubTMDBClient { _, _ in withRecommendations })
        await viewModel.load()
        #expect(viewModel.moreLikeThis.map(\.id) == [3])
        #expect(viewModel.moreLikeThisEndpoint == .movieRecommendations(1))

        let similarOnly = #"{"id": 5, "name": "Show", "recommendations": {"results": []}, "similar": {"results": [\#(JSON.show(6))]}}"#
        let tv = TVDetailViewModel(id: 5, client: StubTMDBClient { _, _ in similarOnly })
        await tv.load()
        #expect(tv.moreLikeThis.map(\.id) == [6])
        #expect(tv.moreLikeThisEndpoint == .similarTV(5))
    }

    @Test func videosSortTrailersFirst() {
        let videos = [
            Video(id: "a", key: "a", name: "Clip", site: "YouTube", type: "Clip", official: true, publishedAt: nil),
            Video(id: "b", key: "b", name: "Teaser", site: "YouTube", type: "Teaser", official: true, publishedAt: nil),
            Video(id: "c", key: "c", name: "Trailer", site: "YouTube", type: "Trailer", official: false, publishedAt: nil),
            Video(id: "d", key: "d", name: "Vimeo", site: "Vimeo", type: "Trailer", official: true, publishedAt: nil),
        ]
        #expect(Video.sortedForDisplay(videos).map(\.id) == ["c", "b", "a"])
    }
}
