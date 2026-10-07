import Foundation
import Observation

/// Which kinds of result a search covers.
enum SearchScope: String, CaseIterable, Identifiable, Sendable {
    case all, movies, tv, people

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all: "All"
        case .movies: "Movies"
        case .tv: "TV"
        case .people: "People"
        }
    }
}

@MainActor
@Observable
final class SearchViewModel {
    var query = ""
    var scope: SearchScope = .all
    /// The query whose results are currently shown
    private(set) var activeQuery = ""
    /// The scope of the results currently shown
    private(set) var activeScope: SearchScope = .all
    let results: PagedResults<SearchItem>
    private(set) var suggestedCollections: [DiscoveryCollection] = []
    /// Genre names for search result rows; empty until loaded (rows then skip genres)
    private(set) var movieGenres: [Int: String] = [:]
    private(set) var tvGenres: [Int: String] = [:]

    @ObservationIgnored private let client: any TMDBClient
    @ObservationIgnored private let debounce: Duration
    @ObservationIgnored private let loadSettings: @MainActor () -> DiscoverSettings
    let history: RecentHistoryStore

    init(client: any TMDBClient = TMDBService.shared, debounce: Duration = .milliseconds(400),
         loadSettings: @escaping @MainActor () -> DiscoverSettings = { SettingsStore.shared.discover },
         history: RecentHistoryStore = .shared) {
        self.client = client
        self.debounce = debounce
        self.loadSettings = loadSettings
        self.history = history
        self.results = PagedResults(fetcher: { _ in .init(items: [], totalPages: 0) })
    }

    var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// True while typing, before the debounced search for the new query starts.
    var isAwaitingResults: Bool {
        trimmedQuery != activeQuery || scope != activeScope || results.isLoading
    }

    /// Runs the search for the current query and scope after a short debounce. Call from
    /// `.task(id:)` keyed on both so typing cancels the previous search automatically.
    func searchCurrentQuery() async {
        let query = trimmedQuery
        let scope = self.scope
        guard !query.isEmpty else {
            activeQuery = ""
            results.reset()
            return
        }
        // Returning to the tab re-runs the task; keep what's already loaded. An in-flight
        // load for the same search is restarted, since this task replaced (and cancelled) it.
        if query == activeQuery && scope == activeScope && results.hasLoaded {
            return
        }

        // Switching scope for the same query searches straight away; typing waits a moment
        if query != activeQuery {
            do {
                try await Task.sleep(for: debounce)
            } catch {
                return
            }
        }

        activeQuery = query
        activeScope = scope
        let client = self.client
        results.reset { page in
            try await Self.fetchPage(page, query: query, scope: scope, client: client)
        }
        await results.loadNextPage()
    }

    /// One page of results for a query in a scope. "All" uses multi-search; the others use
    /// TMDB's movie, TV and person searches.
    static func fetchPage(_ page: Int, query: String, scope: SearchScope,
                          client: any TMDBClient) async throws -> PagedResults<SearchItem>.Page {
        switch scope {
        case .all:
            let response: TMDBResponse<SearchResult> = try await client.fetch(.search(query).page(page))
            return .init(items: response.results.compactMap(SearchItem.init), totalPages: response.totalPages)
        case .movies:
            let response: TMDBResponse<Movie> = try await client.fetch(.searchMovies(query).page(page))
            return .init(items: response.results.filter { !$0.title.isEmpty }.map(SearchItem.movie),
                         totalPages: response.totalPages)
        case .tv:
            let response: TMDBResponse<TVShow> = try await client.fetch(.searchTV(query).page(page))
            return .init(items: response.results.filter { !$0.name.isEmpty }.map(SearchItem.tv),
                         totalPages: response.totalPages)
        case .people:
            let response: TMDBResponse<PersonSearchResult> = try await client.fetch(.searchPeople(query).page(page))
            return .init(items: response.results.filter { !$0.name.isEmpty }.map(SearchItem.person),
                         totalPages: response.totalPages)
        }
    }

    struct SuggestionOption {
        let title: String
        let endpoint: TMDBEndpoint
        let isMovie: Bool
    }

    /// Rows the empty Search screen picks from. Rows that share a name with a Discover row
    /// use that row's definition (date range and filters), so the same name means the same list.
    func suggestionOptions() -> [SuggestionOption] {
        let settings = loadSettings()
        func discover(_ id: String, isMovie: Bool) -> SuggestionOption? {
            guard let definition = DiscoverListDefinition.find(byId: id),
                  let endpoint = definition.endpoint(using: settings) else { return nil }
            return SuggestionOption(title: definition.title, endpoint: endpoint, isMovie: isMovie)
        }
        return [
            discover("trending-movies", isMovie: true),
            discover("popular-movies", isMovie: true),
            discover("top-rated-movies", isMovie: true),
            SuggestionOption(title: "Now Playing", endpoint: .nowPlayingMovies, isMovie: true),
            discover("upcoming-movies", isMovie: true),
            SuggestionOption(title: "Trending TV", endpoint: .trendingTV, isMovie: false),
            discover("popular-tv", isMovie: false),
            SuggestionOption(title: "Top Rated TV", endpoint: .topRatedTV, isMovie: false),
            SuggestionOption(title: "On The Air", endpoint: .onTheAirTV, isMovie: false),
            SuggestionOption(title: "Airing Today", endpoint: .airingTodayTV, isMovie: false),
        ].compactMap { $0 }
    }

    /// Loads TMDB's movie and TV genre names once (cached for days). Failures just leave
    /// genres off the rows.
    func loadGenresIfNeeded() async {
        guard movieGenres.isEmpty || tvGenres.isEmpty else { return }
        let client = self.client
        async let movies: GenreListResponse? = try? client.fetch(.movieGenres)
        async let shows: GenreListResponse? = try? client.fetch(.tvGenres)
        let (movieList, tvList) = await (movies, shows)
        movieGenres = movieList?.namesByID ?? movieGenres
        tvGenres = tvList?.namesByID ?? tvGenres
    }

    /// Saves the search whose results are showing, when the user opens one of them.
    /// Typing alone never records anything.
    func recordCurrentSearch() {
        guard !activeQuery.isEmpty, activeQuery == trimmedQuery else { return }
        history.recordSearch(activeQuery)
    }

    /// Saves the typed query when the user presses Search (even before results arrive).
    func recordSubmittedSearch() {
        history.recordSearch(trimmedQuery)
    }

    func rowModels() -> [SearchResultRowModel] {
        results.items.map { SearchResultRowModel(item: $0, movieGenres: movieGenres, tvGenres: tvGenres) }
    }

    func loadSuggestionsIfNeeded() async {
        guard suggestedCollections.isEmpty else { return }

        let selected = Array(suggestionOptions().shuffled().prefix(3))
        let client = self.client

        // Fetch the three collections concurrently, then restore the chosen order
        let fetched = await withTaskGroup(of: (Int, DiscoveryCollection?).self) { group in
            for (index, option) in selected.enumerated() {
                group.addTask {
                    do {
                        let items: [SearchItem]
                        if option.isMovie {
                            let response: TMDBResponse<Movie> = try await client.fetch(option.endpoint)
                            items = response.results.prefix(10).map { SearchItem.movie($0) }
                        } else {
                            let response: TMDBResponse<TVShow> = try await client.fetch(option.endpoint)
                            items = response.results.prefix(10).map { SearchItem.tv($0) }
                        }
                        return (index, DiscoveryCollection(id: option.title, title: option.title, items: items))
                    } catch {
                        Log.data.error("Failed to fetch suggestion \(option.title): \(error.localizedDescription)")
                        return (index, nil)
                    }
                }
            }
            var collections: [(Int, DiscoveryCollection)] = []
            for await (index, collection) in group {
                if let collection { collections.append((index, collection)) }
            }
            return collections.sorted { $0.0 < $1.0 }.map(\.1)
        }

        suggestedCollections = fetched
    }
}

struct DiscoveryCollection: Identifiable, Sendable {
    let id: String
    let title: String
    let items: [SearchItem]
}

enum SearchItem: Identifiable, Sendable {
    case movie(Movie)
    case tv(TVShow)
    case person(PersonSearchResult)

    /// Keeps every movie, TV show and person that has a title or name. Titles without a
    /// poster are kept too: in search, hiding them makes TMDB look like it has nothing.
    init?(_ result: SearchResult) {
        if let movie = result.movie, !movie.title.isEmpty {
            self = .movie(movie)
        } else if let tv = result.tv, !tv.name.isEmpty {
            self = .tv(tv)
        } else if let person = result.person, !person.name.isEmpty {
            self = .person(person)
        } else {
            return nil
        }
    }

    var id: String {
        switch self {
        case .movie(let m): return "m-\(m.id)"
        case .tv(let t): return "t-\(t.id)"
        case .person(let p): return "p-\(p.id)"
        }
    }
}

// Helper for multi-search
struct SearchResult: Codable, Sendable {
    let mediaType: String
    let movie: Movie?
    let tv: TVShow?
    let person: PersonSearchResult? 
    
    enum CodingKeys: String, CodingKey {
        case mediaType = "media_type"
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        mediaType = try container.decode(String.self, forKey: .mediaType)
        
        switch mediaType {
        case "movie":
            movie = try Movie(from: decoder)
            tv = nil
            person = nil
        case "tv":
            tv = try TVShow(from: decoder)
            movie = nil
            person = nil
        case "person":
             person = try PersonSearchResult(from: decoder)
             movie = nil
             tv = nil
        default:
            movie = nil
            tv = nil
            person = nil
        }
    }

    /// Writes the wrapped item's fields alongside media_type so cached search pages decode again.
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(mediaType, forKey: .mediaType)
        try movie?.encode(to: encoder)
        try tv?.encode(to: encoder)
        try person?.encode(to: encoder)
    }
}

/// A person in search results.
struct PersonSearchResult: Codable, Sendable {
    let id: Int
    let name: String
    let profilePath: String?
    let knownForDepartment: String?
    let knownFor: [KnownForItem]

    /// One of the titles TMDB lists as what a person is known for.
    struct KnownForItem: Codable, Sendable {
        let id: Int
        let title: String?
        let name: String?
        let mediaType: String?

        var titleOrName: String? { title ?? name }

        enum CodingKeys: String, CodingKey {
            case id, title, name
            case mediaType = "media_type"
        }
    }

    enum CodingKeys: String, CodingKey {
        case id, name
        case profilePath = "profile_path"
        case knownForDepartment = "known_for_department"
        case knownFor = "known_for"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(Int.self, forKey: .id)
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? ""
        profilePath = try c.decodeIfPresent(String.self, forKey: .profilePath)
        knownForDepartment = try c.decodeIfPresent(String.self, forKey: .knownForDepartment)
        knownFor = try c.decodeIfPresent(LossyArray<KnownForItem>.self, forKey: .knownFor)?.elements ?? []
    }
}
