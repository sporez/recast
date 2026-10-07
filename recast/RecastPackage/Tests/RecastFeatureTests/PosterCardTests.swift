import Testing
@testable import RecastFeature

@Suite("Poster card subtitle")
struct PosterCardTests {
    @Test("Mixed lists put the type in the subtitle, not beside the title")
    func mixedListSubtitle() {
        #expect(PosterCard.subtitleText(type: .movie, subtitle: "1994", showMediaType: true) == "Movie · 1994")
        #expect(PosterCard.subtitleText(type: .tv, subtitle: nil, showMediaType: true) == "TV")
    }

    @Test func singleTypeListsShowJustTheDate() {
        #expect(PosterCard.subtitleText(type: .movie, subtitle: "Oct 29", showMediaType: false) == "Oct 29")
        #expect(PosterCard.subtitleText(type: .tv, subtitle: nil, showMediaType: false) == nil)
    }
}
