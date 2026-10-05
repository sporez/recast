import Foundation
import Observation

@MainActor
@Observable
final class SeasonDetailViewModel {
    private(set) var season: Season?
    private(set) var isLoading = false
    private(set) var error: String?

    @ObservationIgnored private let client: any TMDBClient

    init(client: any TMDBClient = TMDBService.shared) {
        self.client = client
    }

    func load(seriesId: Int, seasonNumber: Int) async {
        guard season == nil else { return }
        isLoading = true
        error = nil
        defer { isLoading = false }

        do {
            season = try await client.fetch(.tvSeasonDetails(seriesId, seasonNumber))
        } catch {
            if !error.isCancellation {
                self.error = error.localizedDescription
            }
        }
    }
}
