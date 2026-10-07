import Foundation

/// How a title's TMDB user score should be shown.
enum ScoreDisplay: Equatable {
    /// No votes yet: show "No ratings yet" rather than a 0% score
    case unrated
    case rated(Double)

    init(voteAverage: Double, voteCount: Int) {
        self = voteAverage > 0 && voteCount > 0 ? .rated(voteAverage) : .unrated
    }
}
