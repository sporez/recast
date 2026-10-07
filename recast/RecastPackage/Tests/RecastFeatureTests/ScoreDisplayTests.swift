import Testing
@testable import RecastFeature

@Suite("Score display")
struct ScoreDisplayTests {
    @Test func titleWithNoVotesIsUnrated() {
        #expect(ScoreDisplay(voteAverage: 0, voteCount: 0) == .unrated)
        #expect(ScoreDisplay(voteAverage: 0, voteCount: 12) == .unrated)
        #expect(ScoreDisplay(voteAverage: 6.5, voteCount: 0) == .unrated)
    }

    @Test func ratedTitleKeepsItsScore() {
        #expect(ScoreDisplay(voteAverage: 7.6, voteCount: 21_000) == .rated(7.6))
    }
}
