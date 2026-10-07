import Testing
@testable import RecastFeature

@Suite("Score display")
struct ScoreDisplayTests {
    @Test func titleWithNoVotesIsUnrated() {
        #expect(ScoreDisplay(voteAverage: 0, voteCount: 0) == .unrated)
        #expect(ScoreDisplay(voteAverage: 0, voteCount: 12) == .unrated)
        #expect(ScoreDisplay(voteAverage: 6.5, voteCount: 0) == .unrated)
    }

    @Test("Under 50 votes the average isn't shown")
    func tooFewVotes() {
        #expect(ScoreDisplay(voteAverage: 10, voteCount: 3) == .tooFewVotes)
        #expect(ScoreDisplay(voteAverage: 8, voteCount: 49) == .tooFewVotes)
        #expect(ScoreDisplay(voteAverage: 8, voteCount: 50) == .rated(8))
    }

    @Test func voteCountText() {
        #expect(ScoreDisplay.voteCountText(21_000).hasSuffix(" votes"))
        #expect(ScoreDisplay.voteCountText(87) == "87 votes")
    }

    @Test func ratedTitleKeepsItsScore() {
        #expect(ScoreDisplay(voteAverage: 7.6, voteCount: 21_000) == .rated(7.6))
    }
}
