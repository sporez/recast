import Foundation
import Testing
@testable import RecastFeature

private func decode<T: Decodable>(_ type: T.Type, _ json: String) throws -> T {
    try JSONDecoder().decode(T.self, from: Data(json.utf8))
}

@Suite("TMDB model decoding")
struct DecodingTests {
    @Test func movieToleratesNullOverviewAndRating() throws {
        let movie = try decode(Movie.self, """
        {"id": 1, "title": "Obscure", "overview": null, "poster_path": null,
         "release_date": "", "vote_average": null, "vote_count": null, "popularity": 0.5}
        """)
        #expect(movie.overview == "")
        #expect(movie.voteAverage == 0)
        #expect(movie.voteCount == 0)
        #expect(movie.title == "Obscure")
    }

    @Test func tvShowToleratesMissingFields() throws {
        let show = try decode(TVShow.self, """
        {"id": 2, "name": "Show", "seasons": [{"id": 9, "season_number": 1, "name": null}]}
        """)
        #expect(show.overview == "")
        #expect(show.popularity == 0)
        #expect(show.seasons?.first?.name == "")
    }

    @Test func responseSkipsMalformedItems() throws {
        let response = try decode(TMDBResponse<Movie>.self, """
        {"page": 1, "total_pages": 3, "total_results": 50,
         "results": [{"id": 1, "title": "Good"}, {"title": "No id"}, {"id": 3, "title": "Also good"}]}
        """)
        #expect(response.results.map(\.id) == [1, 3])
        #expect(response.totalPages == 3)
    }

    @Test func multiSearchDecodesEachMediaType() throws {
        let response = try decode(TMDBResponse<SearchResult>.self, """
        {"page": 1, "total_pages": 1, "total_results": 4, "results": [
          {"media_type": "movie", "id": 1, "title": "Film"},
          {"media_type": "tv", "id": 2, "name": "Series"},
          {"media_type": "person", "id": 3, "name": "Actor"},
          {"media_type": "collection", "id": 4}
        ]}
        """)
        #expect(response.results.count == 4)
        #expect(response.results[0].movie?.title == "Film")
        #expect(response.results[1].tv?.name == "Series")
        #expect(response.results[3].movie == nil && response.results[3].tv == nil)
    }

    @Test func episodeToleratesNullOverview() throws {
        let episode = try decode(Episode.self, """
        {"id": 5, "name": "Pilot", "overview": null, "episode_number": 1, "vote_average": null}
        """)
        #expect(episode.overview == "")
        #expect(episode.voteAverage == 0)
    }

    @Test func aggregateCreditsTolerateMissingRoleFields() throws {
        let credits = try decode(Credits.self, """
        {"cast": [{"id": 1, "name": "A", "roles": [{"character": "Hero", "episode_count": 3}]}],
         "crew": [{"id": 2, "name": "B", "jobs": [{"job": "Director"}]}]}
        """)
        #expect(credits.cast.first?.displayRole == "Hero")
        #expect(credits.cast.first?.episodeCount == 3)
        #expect(credits.crew.first?.department == "")
    }

    @Test func accountStatesDecodeRatedVariants() throws {
        let unrated = try decode(AccountStates.self, #"{"id": 1, "favorite": true, "rated": false, "watchlist": false}"#)
        let rated = try decode(AccountStates.self, #"{"id": 1, "favorite": false, "rated": {"value": 8.0}, "watchlist": true}"#)
        guard case .unrated = unrated.rated else {
            Issue.record("Expected unrated")
            return
        }
        guard case .rated(let value) = rated.rated else {
            Issue.record("Expected rated")
            return
        }
        #expect(value == 8.0)
        #expect(rated.watchlist)
    }

    @Test func listDetailDropsItemsWithBadIds() throws {
        let detail = try decode(TMDBListDetail.self, """
        {"id": "42", "name": "Mine", "total_pages": 1, "total_results": 2, "results": [
          {"id": 10, "media_type": "movie", "title": "Kept"},
          {"id": "not-a-number", "media_type": "tv", "name": "Dropped"}
        ]}
        """)
        #expect(detail.id == 42)
        #expect(detail.results.map(\.id) == [10])
    }

    @Test func listResponseSkipsListsWithBadIds() throws {
        let response = try decode(TMDBListResponse.self, """
        {"page": 1, "total_pages": 1, "total_results": 2, "results": [
          {"id": 7, "name": "Good", "number_of_items": 4},
          {"id": "abc", "name": "Bad"}
        ]}
        """)
        #expect(response.results.map(\.id) == [7])
        #expect(response.results.first?.itemCount == 4)
    }
}
