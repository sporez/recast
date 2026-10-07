import Foundation
import Testing
@testable import RecastFeature

@MainActor
@Suite("Watch providers")
struct WatchProvidersTests {
    private let json = #"{"id": 1, "results": {"GB": {"link": "https://x", "flatrate": [{"provider_id": 8, "provider_name": "Netflix", "display_priority": 1}]}}}"#

    @Test func usesTheGivenRegion() async {
        let json = self.json
        let viewModel = WatchProvidersViewModel(id: 1, type: .movie, region: "GB", client: StubTMDBClient { _, _ in json })
        await viewModel.load()
        #expect(viewModel.providerResult?.flatrate?.first?.providerName == "Netflix")
        #expect(!viewModel.isUnavailableInRegion)
    }

    @Test func missingRegionIsNotAnError() async {
        let json = self.json
        let viewModel = WatchProvidersViewModel(id: 1, type: .movie, region: "US", client: StubTMDBClient { _, _ in json })
        await viewModel.load()
        #expect(viewModel.isUnavailableInRegion)
        #expect(viewModel.error == nil)
    }

    @Test func networkFailureIsAnError() async {
        let viewModel = WatchProvidersViewModel(id: 1, type: .movie, region: "US", client: StubTMDBClient { _, _ in throw StubError() })
        await viewModel.load()
        #expect(viewModel.error == "stub failure")
        #expect(!viewModel.isUnavailableInRegion)
    }
}

@Suite("Where to Watch summary")
struct WatchSummaryTests {
    private func provider(_ id: Int, _ name: String, priority: Int) -> String {
        #"{"provider_id": \#(id), "provider_name": "\#(name)", "display_priority": \#(priority)}"#
    }

    @Test("Streaming merges subscription, free and ads; rent/buy drops services already streaming")
    func summary() throws {
        let json = #"""
        {"flatrate": [\#(provider(8, "Netflix", priority: 2))],
         "free": [\#(provider(73, "Tubi", priority: 5))],
         "rent": [\#(provider(2, "Apple TV", priority: 1)), \#(provider(8, "Netflix", priority: 2))],
         "buy": [\#(provider(2, "Apple TV", priority: 1)), \#(provider(3, "Google Play", priority: 3))]}
        """#
        let result = try JSONDecoder().decode(WatchProviderResult.self, from: Data(json.utf8))
        let summary = WatchSummary(result: result)
        #expect(summary.stream.map(\.providerName) == ["Netflix", "Tubi"])
        #expect(summary.rentOrBuy.map(\.providerName) == ["Apple TV", "Google Play"])
    }

    @Test func noProvidersInRegion() {
        #expect(WatchSummary(result: nil).isEmpty)
    }

    @MainActor
    @Test("The sheet uses providers loaded with the details instead of fetching again")
    func preloadedProvidersSkipTheRequest() async throws {
        let json = #"{"results": {"US": {"flatrate": [\#(provider(337, "Disney Plus", priority: 1))]}}}"#
        let response = try JSONDecoder().decode(WatchProviderResponse.self, from: Data(json.utf8))
        let client = StubTMDBClient { _, _ in throw StubError() }
        let viewModel = WatchProvidersViewModel(id: 1, type: .movie, region: "US", preloaded: response, client: client)
        await viewModel.load()
        #expect(viewModel.providerResult?.flatrate?.first?.providerName == "Disney Plus")
        #expect(client.calls.isEmpty)
    }

    @Test func futureDates() {
        let today = DateUtils.inputFormatter.date(from: "2026-10-06")!
        #expect(DateUtils.isInFuture("2027-12-15", relativeTo: today))
        #expect(!DateUtils.isInFuture("2017-10-02", relativeTo: today))
        #expect(!DateUtils.isInFuture(nil, relativeTo: today))
    }
}
