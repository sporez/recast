import Testing
@testable import RecastFeature

@Suite("Rating scale")
struct RatingScaleTests {
    @Test("Values snap to TMDB's half-point steps between 0.5 and 10")
    func normalized() {
        #expect(RatingScale.normalized(7.5) == 7.5)
        #expect(RatingScale.normalized(7.3) == 7.5)
        #expect(RatingScale.normalized(7.2) == 7)
        #expect(RatingScale.normalized(0) == 0.5)
        #expect(RatingScale.normalized(11) == 10)
    }

    @Test func text() {
        #expect(RatingScale.text(8) == "8")
        #expect(RatingScale.text(7.5) == "7.5")
        #expect(RatingScale.text(0.5) == "0.5")
    }

    @Test("A 7/10 shows three and a half stars, not four")
    func starFills() {
        #expect(RatingScale.starFills(7) == [1, 1, 1, 0.5, 0])
        #expect(RatingScale.starFills(7.5) == [1, 1, 1, 0.75, 0])
        #expect(RatingScale.starFills(10) == [1, 1, 1, 1, 1])
    }
}
