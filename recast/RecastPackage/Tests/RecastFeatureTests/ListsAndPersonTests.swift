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
        // Watchlist and Favorites are always listed, even when empty
        #expect(viewModel.allLists.map(\.id) == ["watchlist", "favorites"])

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

        #expect(viewModel.allLists.map(\.id) == ["watchlist", "1", "2"])
        #expect(viewModel.error == "Some lists couldn't be loaded.")
    }

    @Test("An empty custom list still shows, without fetching its items")
    func emptyListsAreKept() async {
        let client = StubTMDBClient { _, endpoint in
            switch endpoint {
            case .accountLists:
                return JSON.page([#"{"id": 5, "name": "Weekend picks", "item_count": 0}"#])
            case .v3ListDetails:
                throw StubError()
            default:
                return JSON.page([])
            }
        }
        let session = self.session
        let viewModel = ListsViewModel(client: client, sessionProvider: { session })

        await viewModel.load()

        #expect(viewModel.allLists.map(\.id) == ["watchlist", "favorites", "5"])
        #expect(viewModel.allLists.last?.count == 0)
        #expect(client.calls.allSatisfy { if case .v3ListDetails = $0.endpoint { false } else { true } })
    }

    @Test("Counts cover the whole list; items come newest saved first, movies and shows interleaved")
    func countsAndOrder() async {
        let client = StubTMDBClient { _, endpoint in
            switch endpoint {
            case .accountWatchlistMovies:
                return #"{"page": 1, "total_pages": 3, "total_results": 47, "results": [\#(JSON.movie(1)), \#(JSON.movie(2))]}"#
            case .accountWatchlistTV:
                return #"{"page": 1, "total_pages": 1, "total_results": 3, "results": [\#(JSON.show(10))]}"#
            default:
                return JSON.page([])
            }
        }
        let session = self.session
        let viewModel = ListsViewModel(client: client, sessionProvider: { session })

        await viewModel.load()

        let watchlist = viewModel.allLists.first { $0.id == "watchlist" }
        #expect(watchlist?.count == 50)
        #expect(watchlist?.items.map(\.listKey) == ["movie-1", "tv-10", "movie-2"])
        let sortParams = client.calls.compactMap { $0.endpoint.queryItems.first { $0.name == "sort_by" }?.value }
        #expect(sortParams.contains("created_at.desc"))
    }

    @Test("With list access, lists come from v4, which says when each changed")
    func v4ListsCarryUpdatedDate() async {
        let client = StubTMDBClient { _, endpoint in
            switch endpoint {
            case .v4AccountLists:
                return JSON.page([#"{"id": 8, "name": "Neilsworrld", "number_of_items": 2, "updated_at": "2026-10-06 14:02:11 UTC"}"#])
            case .v3ListDetails:
                return #"{"id": 8, "name": "Neilsworrld", "items": [\#(JSON.movie(3))]}"#
            default:
                return JSON.page([])
            }
        }
        let session = AccountSession(sessionId: "s", accountId: 1, v4AccountId: "abc")
        let viewModel = ListsViewModel(client: client, sessionProvider: { session })

        await viewModel.load()

        let list = viewModel.allLists.first { $0.id == "8" }
        #expect(list?.count == 2)
        let today = DateUtils.inputFormatter.date(from: "2026-10-06")!
        #expect(list?.updatedText(today: today) == "today")
    }
}

@Suite("Person credits")
struct PersonCreditsTests {
    private func credit(_ json: String) throws -> PersonCreditItem {
        try JSONDecoder().decode(PersonCreditItem.self, from: Data(json.utf8))
    }

    @Test("Cast and crew credits decode the fields used for ranking and grouping")
    func creditFieldsDecode() throws {
        let json = #"""
        {"cast": [{"id": 1668, "name": "Friends", "media_type": "tv", "character": "Chandler Bing",
                   "episode_count": 236, "vote_count": 9000, "popularity": 120.5, "genre_ids": [35], "credit_id": "c1"}],
         "crew": [{"id": 9, "title": "A Film", "media_type": "movie", "job": "Producer", "department": "Production"}]}
        """#
        let credits = try JSONDecoder().decode(PersonCombinedCredits.self, from: Data(json.utf8))
        let role = try #require(credits.cast.first)
        #expect(role.episodeCount == 236)
        #expect(role.voteCount == 9000)
        #expect(role.genreIds == [35])
        let job = try #require(credits.crew.first)
        #expect(job.job == "Producer")
        #expect(job.department == "Production")
        #expect(job.voteCount == 0)
    }

    /// Modelled on Matthew Perry: newest-first puts posthumous documentaries and archive
    /// footage ahead of Friends.
    static let perryCast = #"""
    [{"id": 101, "name": "The One About Matthew Perry", "media_type": "tv", "first_air_date": "2024-10-01", "character": "Self (archive footage)", "vote_count": 4, "genre_ids": [99]},
     {"id": 102, "title": "Hollywood Demons", "media_type": "movie", "release_date": "2024-06-01", "character": "Self (archive footage)", "vote_count": 2, "genre_ids": [99]},
     {"id": 103, "title": "Matthew Perry: A Hollywood Tragedy", "media_type": "movie", "release_date": "2024-03-01", "character": "Himself", "vote_count": 3},
     {"id": 104, "name": "The Tonight Show", "media_type": "tv", "first_air_date": "2014-02-17", "character": "Guest", "vote_count": 300, "genre_ids": [10767, 35]},
     {"id": 1668, "name": "Friends", "media_type": "tv", "first_air_date": "1994-09-22", "character": "Chandler Bing", "vote_count": 9000, "episode_count": 236},
     {"id": 10096, "title": "17 Again", "media_type": "movie", "release_date": "2009-03-11", "character": "Mike O'Donnell", "vote_count": 6000},
     {"id": 2069, "title": "The Whole Nine Yards", "media_type": "movie", "release_date": "2000-02-18", "character": "Oz", "vote_count": 2500}]
    """#

    @Test("Known For leads with what people recognise, not the newest appearance")
    func knownForRanksByRecognition() throws {
        let cast = try JSONDecoder().decode([PersonCreditItem].self, from: Data(Self.perryCast.utf8))
        let result = PersonDetailViewModel.knownFor(cast: cast, crew: [], department: "Acting")
        #expect(result.map(\.titleOrName) == ["Friends", "17 Again", "The Whole Nine Yards"])
    }

    @Test("A director's Known For is what they directed, not their cameos")
    func directorKnownFor() throws {
        let cast = try [credit(#"{"id": 1, "title": "Cameo", "media_type": "movie", "character": "Korg", "vote_count": 20000}"#)]
        let crew = try [
            credit(#"{"id": 2, "title": "Film A", "media_type": "movie", "job": "Director", "department": "Directing", "vote_count": 5000}"#),
            credit(#"{"id": 3, "title": "Film B", "media_type": "movie", "job": "Director", "department": "Directing", "vote_count": 8000}"#),
            credit(#"{"id": 3, "title": "Film B", "media_type": "movie", "job": "Screenplay", "department": "Writing", "vote_count": 8000}"#),
        ]
        let result = PersonDetailViewModel.knownFor(cast: cast, crew: crew, department: "Directing")
        #expect(result.map(\.titleOrName) == ["Film B", "Film A"])
    }

    @Test("With no credits in their department, Known For falls back to everything")
    func knownForFallback() throws {
        let cast = try [credit(#"{"id": 1, "title": "Only Role", "media_type": "movie", "character": "Lead", "vote_count": 10}"#)]
        #expect(PersonDetailViewModel.knownFor(cast: cast, crew: [], department: "Writing").map(\.id) == [1])
    }

    @Test("Repeat roles in one title collapse; a movie and show sharing an id don't; untitled credits drop")
    func knownForCollapsesRepeatRoles() throws {
        let cast = try [
            credit(#"{"id": 1, "title": "Old", "media_type": "movie", "vote_count": 30}"#),
            credit(#"{"id": 2, "name": "Show", "media_type": "tv", "character": "A", "vote_count": 50}"#),
            credit(#"{"id": 2, "name": "Show", "media_type": "tv", "character": "B", "vote_count": 50}"#),
            credit(#"{"id": 1, "name": "Same id, TV", "media_type": "tv", "vote_count": 40}"#),
            credit(#"{"id": 3, "media_type": "movie", "vote_count": 99}"#),
        ]

        let result = PersonDetailViewModel.knownFor(cast: cast, crew: [], department: "Acting")

        #expect(result.map(\.creditKey) == ["tv-2", "tv-1", "movie-1"])
    }
}

@MainActor
@Suite("Managing lists")
struct ListManagementTests {
    let session = AccountSession(sessionId: "s", accountId: 1, v4AccountId: "abc")
    let list = TMDBList(id: 8, name: "Neilsworrld", description: "", posterPath: nil, backdropPath: nil,
                        itemCount: 2, averageRating: nil, runtime: nil, isPublic: false)

    @Test("Rename sends a PUT to the list, clears cached lists and reloads")
    func rename() async {
        let client = StubTMDBClient { method, _ in method == "GET" ? JSON.page([]) : JSON.ok }
        let session = self.session
        let viewModel = ListsViewModel(client: client, sessionProvider: { session })

        let renamed = await viewModel.rename(list, to: "  Weekend picks ")

        #expect(renamed)
        #expect(client.calls("PUT") == [.v4UpdateList(listId: 8)])
        #expect(client.invalidations == 1)
        #expect(!client.calls("GET").isEmpty)
    }

    @Test("Renaming to the same or an empty name does nothing")
    func renameNoOp() async {
        let client = StubTMDBClient { _, _ in JSON.ok }
        let viewModel = ListsViewModel(client: client, sessionProvider: { nil })
        #expect(await viewModel.rename(list, to: "Neilsworrld") == false)
        #expect(await viewModel.rename(list, to: "   ") == false)
        #expect(client.calls.isEmpty)
    }

    @Test func delete() async {
        let client = StubTMDBClient { method, _ in method == "GET" ? JSON.page([]) : JSON.ok }
        let session = self.session
        let viewModel = ListsViewModel(client: client, sessionProvider: { session })
        #expect(await viewModel.delete(list))
        #expect(client.calls("DELETE") == [.v4DeleteList(listId: 8)])
    }

    @Test("A failed rename is reported")
    func renameFailure() async {
        let client = StubTMDBClient { _, _ in throw StubError() }
        let viewModel = ListsViewModel(client: client, sessionProvider: { nil })
        #expect(await viewModel.rename(list, to: "New") == false)
        #expect(viewModel.actionError?.contains("Couldn't rename Neilsworrld") == true)
    }
}
