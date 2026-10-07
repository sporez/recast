import Testing
@testable import RecastFeature

@Suite("Media formatting")
struct MediaFormatTests {
    @Test(arguments: [
        (nil, nil), (0, nil), (-5, nil), (45, "45m"), (60, "1h"), (125, "2h 5m"), (120, "2h"),
    ] as [(Int?, String?)])
    func runtime(minutes: Int?, expected: String?) {
        #expect(MediaFormat.runtime(minutes: minutes) == expected)
    }

    @Test func seasonCount() {
        #expect(MediaFormat.seasonCount(nil) == nil)
        #expect(MediaFormat.seasonCount(0) == nil)
        #expect(MediaFormat.seasonCount(1) == "1 Season")
        #expect(MediaFormat.seasonCount(10) == "10 Seasons")
    }

    @Test func episodeCount() {
        #expect(MediaFormat.episodeCount(nil) == nil)
        #expect(MediaFormat.episodeCount(0) == nil)
        #expect(MediaFormat.episodeCount(1) == "1 ep")
        #expect(MediaFormat.episodeCount(24) == "24 eps")
    }

    @Test func itemCount() {
        #expect(MediaFormat.itemCount(0) == "0 items")
        #expect(MediaFormat.itemCount(1) == "1 item")
        #expect(MediaFormat.itemCount(2) == "2 items")
    }
}
