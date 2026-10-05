import Foundation
import Synchronization
import Testing
@testable import RecastFeature

@MainActor
@Suite("ListsViewModel")
struct ListsViewModelTests {
    let session = AccountSession(sessionId: "s", accountId: 1, v4AccountId: nil)

    @Test func signedOutClearsPreviousLists() async {
        let signedIn = Mutex(true)
        let session = self.session
        let client = StubTMDBClient { _, endpoint in
            switch endpoint {
            case .accountFavoriteMovies: return JSON.page([JSON.movie(1)])
            case .accountLists: return JSON.page([])
            default: return JSON.page([])
            }
        }
        let viewModel = ListsViewModel(client: client, sessionProvider: { signedIn.withLock { $0 } ? session : nil })

        await viewModel.load()
        #expect(viewModel.allLists.map(\.id) == ["favorites"])

        signedIn.withLock { $0 = false }
        await viewModel.load()
        #expect(viewModel.allLists.isEmpty)
    }

    @Test func movieAndShowWithSameIdAreBothKept() async {
        let client = StubTMDBClient { _, endpoint in
            switch endpoint {
            case .accountWatchlistMovies: return JSON.page([JSON.movie(77)])
            case .accountWatchlistTV: return JSON.page([JSON.show(77)])
            default: return JSON.page([])
            }
        }
        let session = self.session
        let viewModel = ListsViewModel(client: client, sessionProvider: { session })

        await viewModel.load()

        let watchlist = viewModel.allLists.first { $0.id == "watchlist" }
        #expect(Set(watchlist?.items.map(\.listKey) ?? []) == ["movie-77", "tv-77"])
    }

    @Test func customListsKeepAccountOrderAndPartialFailuresShowBanner() async {
        let client = StubTMDBClient { _, endpoint in
            switch endpoint {
            case .accountFavoriteMovies, .accountFavoriteTV:
                throw StubError()
            case .accountLists:
                return JSON.page([#"{"id": 1, "name": "First", "item_count": 1, "list_type": "movie"}"#,
                                  #"{"id": 2, "name": "Second", "item_count": 1, "list_type": "movie"}"#])
            case .v3ListDetails(let listId):
                if listId == 1 { try await Task.sleep(for: .milliseconds(50)) }
                return #"{"id": \#(listId), "name": "L", "item_count": 1, "items": [{"id": \#(listId * 10), "media_type": "movie", "title": "T"}]}"#
            default:
                return JSON.page([])
            }
        }
        let session = self.session
        let viewModel = ListsViewModel(client: client, sessionProvider: { session })

        await viewModel.load()

        #expect(viewModel.allLists.map(\.id) == ["1", "2"])
        #expect(viewModel.error == "Some lists couldn't be loaded.")
    }
}

@Suite("Person credits")
struct PersonCreditsTests {
    private func credit(_ json: String) throws -> PersonCreditItem {
        try JSONDecoder().decode(PersonCreditItem.self, from: Data(json.utf8))
    }

    @Test func knownForSortsNewestFirstAndCollapsesRepeatRoles() throws {
        let cast = try [
            credit(#"{"id": 1, "title": "Old", "media_type": "movie", "release_date": "1999-01-01"}"#),
            credit(#"{"id": 2, "name": "Show", "media_type": "tv", "first_air_date": "2020-01-01", "character": "A"}"#),
            credit(#"{"id": 2, "name": "Show", "media_type": "tv", "first_air_date": "2020-01-01", "character": "B"}"#),
            credit(#"{"id": 1, "name": "Same id, TV", "media_type": "tv", "first_air_date": "2010-01-01"}"#),
            credit(#"{"id": 3, "media_type": "movie"}"#),
        ]

        let result = PersonDetailViewModel.knownFor(cast)

        #expect(result.map(\.creditKey) == ["tv-2", "tv-1", "movie-1"])
    }
}
