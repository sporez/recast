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

@Suite("Artwork fallbacks")
struct ArtworkFallbackTests {
    @Test(arguments: [
        ("Matthew Perry", "MP"),
        ("Cher", "C"),
        ("Jean-Claude Van Damme", "JD"),
        ("50 Cent", "5C"),
        ("  ", ""),
    ])
    func initials(name: String, expected: String) {
        #expect(ArtworkFallback.initials(for: name) == expected)
    }

    @Test("The same title always gets the same tint")
    func stableHue() {
        let hue = ArtworkFallback.hue(for: "Friends")
        #expect(hue == ArtworkFallback.hue(for: "Friends"))
        #expect((0..<1).contains(hue))
        #expect(hue != ArtworkFallback.hue(for: "Seinfeld"))
    }
}
