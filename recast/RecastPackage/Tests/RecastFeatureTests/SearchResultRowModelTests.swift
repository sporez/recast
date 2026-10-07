import Foundation
import Testing
@testable import RecastFeature

@Suite("Search result rows")
struct SearchResultRowModelTests {
    private func items(_ json: String) throws -> [SearchItem] {
        let response = try JSONDecoder().decode(TMDBResponse<SearchResult>.self,
                                                from: Data(#"{"results": [\#(json)]}"#.utf8))
        return response.results.compactMap(SearchItem.init)
    }

    private let movieGenres = [18: "Drama", 53: "Thriller", 878: "Science Fiction", 12: "Adventure"]

    @Test("Same-named titles are told apart by year")
    func metaLineShowsKindYearAndScore() throws {
        let rows = try items(#"""
        {"media_type": "movie", "id": 1, "title": "Dune", "release_date": "2021-09-15", "vote_average": 7.8, "vote_count": 12000},
        {"media_type": "movie", "id": 2, "title": "Dune", "release_date": "1984-12-14", "vote_average": 6.2, "vote_count": 3000},
        {"media_type": "tv", "id": 3, "name": "Fargo", "first_air_date": "2014-04-15", "vote_average": 8.3, "vote_count": 2500}
        """#).map { SearchResultRowModel(item: $0) }
        #expect(rows.map(\.meta) == ["Movie · 2021 · ★ 7.8", "Movie · 1984 · ★ 6.2", "TV · 2014 · ★ 8.3"])
    }

    @Test("Missing dates and unrated titles leave those parts out")
    func sparseMeta() throws {
        let row = try #require(try items(#"{"media_type": "movie", "id": 4, "title": "A Short", "vote_average": 0, "vote_count": 0}"#).first)
        #expect(SearchResultRowModel(item: row).meta == "Movie")
    }

    @Test("A different original title explains the match; otherwise genres")
    func detailLine() throws {
        let rows = try items(#"""
        {"media_type": "movie", "id": 5, "title": "Anatomy of a Fall", "original_title": "Anatomie d'une chute", "genre_ids": [18, 53]},
        {"media_type": "movie", "id": 6, "title": "Dune", "original_title": "Dune", "genre_ids": [878, 12, 18, 53]},
        {"media_type": "movie", "id": 7, "title": "Untagged", "genre_ids": []}
        """#).map { SearchResultRowModel(item: $0, movieGenres: movieGenres) }
        #expect(rows.map(\.detail) == ["Anatomie d'une chute", "Science Fiction, Adventure, Drama", nil])
    }

    @Test func personRow() throws {
        let row = try #require(try items(#"""
        {"media_type": "person", "id": 8, "name": "Florence Pugh", "known_for_department": "Acting", "profile_path": "/f.jpg",
         "known_for": [{"id": 1, "title": "Midsommar"}, {"id": 2, "title": "Oppenheimer"}, {"id": 3, "title": "Little Women"}, {"id": 4, "name": "Hawkeye"}]}
        """#).first)
        let model = SearchResultRowModel(item: row)
        #expect(model.isPerson)
        #expect(model.meta == "Person · Acting")
        #expect(model.detail == "Known for Midsommar, Oppenheimer, Little Women")
        #expect(model.destination == .person(8))
    }

    @Test func genreListDecodes() throws {
        let list = try JSONDecoder().decode(GenreListResponse.self, from: Data(#"{"genres": [{"id": 18, "name": "Drama"}]}"#.utf8))
        #expect(list.namesByID == [18: "Drama"])
    }
}
