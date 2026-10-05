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
