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
    @Test func optionalSectionFailuresDontBlockDetails() async {
        let client = StubTMDBClient { _, endpoint in
            switch endpoint {
            case .movieDetails: return JSON.movie(1, title: "Main")
            case .similarMovies: return JSON.page([JSON.movie(2)])
            default: throw StubError()
            }
        }
        let viewModel = MovieDetailViewModel(id: 1, client: client)

        await viewModel.load()

        #expect(viewModel.movie?.title == "Main")
        #expect(viewModel.cast.isEmpty)
        #expect(viewModel.similar.map(\.id) == [2])
        #expect(viewModel.loadError == nil)
    }

    @Test func detailFailureShowsErrorAndRetrySucceeds() async {
        let shouldFail = Mutex(true)
        let client = StubTMDBClient { _, endpoint in
            if case .tvDetails = endpoint {
                if shouldFail.withLock({ $0 }) { throw StubError() }
                return JSON.show(3, name: "Series")
            }
            if case .tvExternalIds = endpoint { return #"{"imdb_id": "tt123"}"# }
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
