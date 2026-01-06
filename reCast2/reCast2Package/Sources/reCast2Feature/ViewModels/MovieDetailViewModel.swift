import SwiftUI
import Combine

@MainActor
class MovieDetailViewModel: ObservableObject {
    @Published var movie: Movie?
    @Published var cast: [CastMember] = []
    @Published var crew: [CrewMember] = []
    @Published var videos: [Video] = []
    @Published var similar: [Movie] = []
    @Published var isLoading = false
    @Published var error: String?
    
    private let id: Int
    
    init(id: Int) {
        self.id = id
    }
    
    func load() async {
        isLoading = true
        do {
            async let movieResp: Movie = TMDBService.shared.fetch(.movieDetails(id))
            async let creditsResp: Credits = TMDBService.shared.fetch(.movieCredits(id))
            async let videosResp: VideoResponse = TMDBService.shared.fetch(.movieVideos(id))
            async let similarResp: TMDBResponse<Movie> = TMDBService.shared.fetch(.similarMovies(id))
            
            let (m, c, v, s) = try await (movieResp, creditsResp, videosResp, similarResp)
            
            self.movie = m
            self.cast = c.cast
            self.crew = c.crew
            
            // Filter and sort videos
            let allVideos = v.results.filter { $0.site == "YouTube" }
            self.videos = allVideos.sorted { v1, v2 in
                // Priority: Official Trailer > Trailer > Official Teaser > Teaser > Others
                
                func getScore(_ video: Video) -> Int {
                    var score = 0
                    if video.type == "Trailer" { score += 10 }
                    if video.type == "Teaser" { score += 5 }
                    if video.official { score += 2 }
                    return score
                }
                
                let v1Score = getScore(v1)
                let v2Score = getScore(v2)
                
                if v1Score != v2Score {
                    return v1Score > v2Score
                }
                
                // Secondary sort: Newest first (if dates exist), otherwise by name
                if let d1 = v1.publishedAt, let d2 = v2.publishedAt {
                    return d1 > d2
                }
                return v1.name < v2.name
            }
            
            self.similar = s.results
            
        } catch {
            self.error = error.localizedDescription
        }
        isLoading = false
    }
    
    var bestTrailer: Video? {
        // Return the first video from the sorted list, which should be the "best" one
        return videos.first
    }
}
