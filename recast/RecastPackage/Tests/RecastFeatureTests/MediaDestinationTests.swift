import Testing
@testable import RecastFeature

@Suite("Media destinations")
struct MediaDestinationTests {
    @Test("The same title is the same destination whatever preview it carries")
    func equalityIgnoresPreview() {
        let plain = MediaDestination.movie(10)
        let withPreview = MediaDestination.movie(10, preview: MediaPreview(title: "Thor", posterPath: "/p.jpg"))
        #expect(plain == withPreview)
        #expect(Set([plain, withPreview]).count == 1)
    }

    @Test func personEqualityIgnoresContext() {
        let context = CreditSource(id: 1668, type: .tv, title: "Friends").context(role: "Chandler Bing", episodeCount: 236)
        #expect(MediaDestination.person(5, context: context) == .person(5))
    }

    @Test("A movie and a TV show with the same id are different destinations")
    func typesDiffer() {
        #expect(MediaDestination.movie(1) != .tv(1))
        #expect(MediaDestination.tv(1) != .person(1))
    }

    @Test func creditContextDropsEmptyRolesAndZeroEpisodes() {
        let context = CreditSource(id: 1, type: .movie, title: "Film").context(role: "", episodeCount: 0)
        #expect(context.role == nil)
        #expect(context.episodeCount == nil)
    }
}
