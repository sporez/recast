import Foundation
import Synchronization
import Testing
@testable import RecastFeature

@MainActor
@Suite("DiscoverViewModel")
struct DiscoverViewModelTests {
    private func settings(enabled: [String]) -> DiscoverSettings {
        var settings = DiscoverSettings.defaultSettings()
        settings.enabledListIds = Set(enabled)
        return settings
    }

    private func titles(_ viewModel: DiscoverViewModel) -> [String] {
        viewModel.sections.map(\.title)
    }

    @Test func sectionsFollowUserOrder() async {
        var settings = settings(enabled: ["trending-movies", "popular-tv"])
        settings.orderedListIds.removeAll { $0 == "popular-tv" }
        settings.orderedListIds.insert("popular-tv", at: 0)
        let client = StubTMDBClient { _, endpoint in
            endpoint == .popularTV ? JSON.page([JSON.show(1)]) : JSON.page([JSON.movie(2)])
        }
        let viewModel = DiscoverViewModel(client: client, loadSettings: { settings }, sessionProvider: { nil })

        await viewModel.loadData()

        #expect(viewModel.sections.map(\.id) == ["popular-tv", "trending-movies"])
        #expect(viewModel.errorMessage == nil)
        #expect(!viewModel.isLoading)
    }

    @Test("A rejected key is flagged so Discover can send the user to fix it")
    func rejectedKeyIsFlagged() async {
        let settings = settings(enabled: ["trending-movies"])
        let client = StubTMDBClient { _, _ in throw TMDBError.http(status: 401, message: nil) }
        let viewModel = DiscoverViewModel(client: client, loadSettings: { settings }, sessionProvider: { nil })

        await viewModel.loadData()

        #expect(viewModel.credentialProblem)
    }

    @Test func missingKeyIsFlagged() async {
        let settings = settings(enabled: ["trending-movies"])
        let client = StubTMDBClient { _, _ in throw TMDBError.missingApiKey }
        let viewModel = DiscoverViewModel(client: client, loadSettings: { settings }, sessionProvider: { nil })

        await viewModel.loadData()

        #expect(viewModel.credentialProblem)
    }

    @Test("Other failures, and a later success, don't flag the key")
    func otherFailuresAreNotCredentialProblems() async {
        let fail = Mutex(true)
        let settings = settings(enabled: ["trending-movies"])
        let client = StubTMDBClient { _, _ in
            if fail.withLock({ $0 }) { throw TMDBError.http(status: 500, message: nil) }
            return JSON.page([JSON.movie(1)])
        }
        let viewModel = DiscoverViewModel(client: client, loadSettings: { settings }, sessionProvider: { nil })

        await viewModel.loadData()
        #expect(!viewModel.credentialProblem)

        fail.withLock { $0 = false }
        await viewModel.loadData(bypassCache: true)
        #expect(!viewModel.credentialProblem)
    }

    @Test func failedRefreshKeepsPreviousSection() async {
        let fail = Mutex(false)
        let settings = settings(enabled: ["trending-movies", "popular-movies"])
        let client = StubTMDBClient { _, endpoint in
            if endpoint == .popularMovies && fail.withLock({ $0 }) { throw StubError() }
            return JSON.page([JSON.movie(1)])
        }
        let viewModel = DiscoverViewModel(client: client, loadSettings: { settings }, sessionProvider: { nil })

        await viewModel.loadData()
        #expect(viewModel.sections.count == 2)

        fail.withLock { $0 = true }
        await viewModel.loadData(bypassCache: true)

        #expect(viewModel.sections.map(\.id).contains("popular-movies"))
        #expect(viewModel.errorMessage == "Some lists couldn't be refreshed.")
    }

    @Test func totalFailureOnFirstLoadShowsError() async {
        let settings = settings(enabled: ["trending-movies"])
        let client = StubTMDBClient { _, _ in throw StubError() }
        let viewModel = DiscoverViewModel(client: client, loadSettings: { settings }, sessionProvider: { nil })

        await viewModel.loadData()

        #expect(viewModel.sections.isEmpty)
        #expect(viewModel.errorMessage == "stub failure")
        #expect(!viewModel.isLoading)
    }

    @Test func accountListsAreSkippedWhenSignedOut() async {
        let accountListIds = DiscoverListDefinition.allLists.filter { $0.type == .mixed }.map(\.id)
        let settings = settings(enabled: ["trending-movies"] + accountListIds)
        let client = StubTMDBClient { _, _ in JSON.page([JSON.movie(1)]) }
        let viewModel = DiscoverViewModel(client: client, loadSettings: { settings }, sessionProvider: { nil })

        await viewModel.loadData()

        #expect(viewModel.sections.map(\.id) == ["trending-movies"])
        #expect(viewModel.errorMessage == nil)
        #expect(client.calls.count == 1)
    }

    @Test func newerLoadWinsOverSlowerOlderLoad() async throws {
        let callCount = Mutex(0)
        let settings = settings(enabled: ["trending-movies"])
        let client = StubTMDBClient { _, _ in
            let call = callCount.withLock { count in
                count += 1
                return count
            }
            if call == 1 {
                try await Task.sleep(for: .milliseconds(300))
                return JSON.page([JSON.movie(1, title: "Old")])
            }
            return JSON.page([JSON.movie(2, title: "New")])
        }
        let viewModel = DiscoverViewModel(client: client, loadSettings: { settings }, sessionProvider: { nil })

        async let slowLoad: Void = viewModel.loadData()
        try await Task.sleep(for: .milliseconds(30))
        await viewModel.loadData()
        await slowLoad

        #expect(viewModel.sections.first?.items.first?.titleOrName == "New")
    }
}
