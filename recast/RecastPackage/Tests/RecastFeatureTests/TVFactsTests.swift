import Foundation
import Testing
@testable import RecastFeature

@Suite("TV facts")
struct TVFactsTests {
    private func show(_ fields: String) throws -> TVShow {
        try JSONDecoder().decode(TVShow.self, from: Data(#"{"id": 1, "name": "Show", \#(fields)}"#.utf8))
    }

    @Test func endedShowSpansItsYears() throws {
        let friends = try show(#""first_air_date": "1994-09-22", "last_air_date": "2004-05-06", "status": "Ended", "in_production": false"#)
        #expect(friends.yearSpan == "1994–2004")
    }

    @Test func runningShowIsOpenEnded() throws {
        let running = try show(#""first_air_date": "2022-01-05", "last_air_date": "2026-09-30", "status": "Returning Series""#)
        #expect(running.yearSpan == "2022–")
    }

    @Test func singleYearShow() throws {
        #expect(try show(#""first_air_date": "2019-03-01", "last_air_date": "2019-05-01", "status": "Ended""#).yearSpan == "2019")
        #expect(try show(#""status": "Ended""#).yearSpan == nil)
    }

    @Test("Creators, network, episode length and next episode decode")
    func factsDecode() throws {
        let tv = try show(#"""
        "created_by": [{"id": 1, "name": "David Crane"}, {"id": 2, "name": "Marta Kauffman"}],
        "networks": [{"id": 6, "name": "NBC"}],
        "episode_run_time": [0, 22],
        "next_episode_to_air": {"id": 9, "name": "The One", "air_date": "2026-10-16", "season_number": 3, "episode_number": 5},
        "last_episode_to_air": "not an object"
        """#)
        #expect(tv.createdBy?.map(\.name) == ["David Crane", "Marta Kauffman"])
        #expect(tv.mainNetwork == "NBC")
        #expect(tv.episodeLength == "22m")
        #expect(tv.nextEpisodeToAir?.episodeNumber == 5)
        #expect(tv.lastEpisodeToAir == nil)
    }

    @Test func episodeLengthFallsBackToLastEpisode() throws {
        let tv = try show(#""episode_run_time": [], "last_episode_to_air": {"id": 1, "name": "E", "season_number": 1, "episode_number": 1, "runtime": 58}"#)
        #expect(tv.episodeLength == "58m")
    }

    @Test("Content rating uses the region, then the US, skipping blanks")
    func contentRating() throws {
        let json = #"{"results": [{"iso_3166_1": "GB", "rating": ""}, {"iso_3166_1": "US", "rating": "TV-14"}, {"iso_3166_1": "DE", "rating": "12"}]}"#
        let ratings = try JSONDecoder().decode(ContentRatingsResponse.self, from: Data(json.utf8))
        #expect(ratings.rating(for: "DE") == "12")
        #expect(ratings.rating(for: "GB") == "TV-14")
        #expect(ratings.rating(for: "FR") == "TV-14")
    }
}
