import Foundation

/// How a title's TMDB user score should be shown.
enum ScoreDisplay: Equatable {
    /// No votes yet: show "No ratings yet" rather than a 0% score
    case unrated
    /// A handful of votes: an average like 10.0 from three people would mislead
    case tooFewVotes
    case rated(Double)

    /// Fewer votes than this and the average isn't shown on title pages.
    static let minimumVotes = 50

    init(voteAverage: Double, voteCount: Int) {
        if voteAverage <= 0 || voteCount <= 0 {
            self = .unrated
        } else if voteCount < Self.minimumVotes {
            self = .tooFewVotes
        } else {
            self = .rated(voteAverage)
        }
    }

    /// "21K votes".
    static func voteCountText(_ count: Int) -> String {
        "\(count.formatted(.number.notation(.compactName))) votes"
    }
}
