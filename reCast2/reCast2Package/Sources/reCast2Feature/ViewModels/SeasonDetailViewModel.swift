import Foundation
import SwiftUI

@MainActor
class SeasonDetailViewModel: ObservableObject {
    @Published var season: Season?
    @Published var isLoading = false
    @Published var error: String?
    
    func load(seriesId: Int, seasonNumber: Int) async {
        isLoading = true
        defer { isLoading = false }
        
        do {
            let season: Season = try await TMDBService.shared.fetch(.tvSeasonDetails(seriesId, seasonNumber))
            self.season = season
        } catch {
            self.error = error.localizedDescription
        }
    }
}
