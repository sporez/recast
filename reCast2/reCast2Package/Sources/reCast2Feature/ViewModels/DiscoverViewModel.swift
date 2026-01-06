import Foundation
import SwiftUI
import Combine

@MainActor
class DiscoverViewModel: ObservableObject {
    @Published var popularTV: [TVShow] = []
    @Published var popularMovies: [Movie] = []
    @Published var newTV: [TVShow] = []
    @Published var newMovies: [Movie] = []
    
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    func loadData() async {
        isLoading = true
        errorMessage = nil
        
        do {
            async let popularTVResp: TMDBResponse<TVShow> = TMDBService.shared.fetch(.popularTV)
            async let popularMoviesResp: TMDBResponse<Movie> = TMDBService.shared.fetch(.popularMovies)
            async let newTVResp: TMDBResponse<TVShow> = TMDBService.shared.fetch(.onTheAirTV)
            async let newMoviesResp: TMDBResponse<Movie> = TMDBService.shared.fetch(.nowPlayingMovies)
            
            let (ptv, pm, ntv, nm) = try await (popularTVResp, popularMoviesResp, newTVResp, newMoviesResp)
            
            self.popularTV = ptv.results
            self.popularMovies = pm.results
            self.newTV = ntv.results
            self.newMovies = nm.results
            
        } catch {
            self.errorMessage = error.localizedDescription
        }
        
        isLoading = false
    }
}
