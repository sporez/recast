import Foundation
import Observation

/// Loads a TMDB paginated feed one page at a time for infinite scrolling.
@MainActor
@Observable
final class PagedResults<Item> {
    struct Page {
        let items: [Item]
        let totalPages: Int
    }

    typealias Fetcher = @MainActor (_ page: Int) async throws -> Page

    private(set) var items: [Item] = []
    private(set) var isLoading = false
    private(set) var errorMessage: String?
    /// True once the first page has loaded successfully
    private(set) var hasLoaded = false
    private(set) var currentPage = 0
    private(set) var totalPages = 1

    @ObservationIgnored private var fetcher: Fetcher
    @ObservationIgnored private let key: (Item) -> AnyHashable
    @ObservationIgnored private var seenKeys: Set<AnyHashable> = []
    /// Bumped on reset so responses from a previous feed are discarded
    @ObservationIgnored private var generation = 0

    init(key: @escaping (Item) -> AnyHashable, fetcher: @escaping Fetcher) {
        self.key = key
        self.fetcher = fetcher
    }

    var canLoadMore: Bool {
        currentPage < min(totalPages, TMDBEndpoint.maxPage)
    }

    func loadFirstPageIfNeeded() async {
        guard !hasLoaded else { return }
        await loadNextPage()
    }

    func loadNextPage() async {
        guard !isLoading, canLoadMore else { return }
        let generation = self.generation
        isLoading = true
        errorMessage = nil
        defer {
            if generation == self.generation {
                isLoading = false
            }
        }

        do {
            let page = try await fetcher(currentPage + 1)
            guard generation == self.generation, !Task.isCancelled else { return }
            // Popular/trending feeds shift between requests, so the same title can appear on two pages
            items += page.items.filter { seenKeys.insert(key($0)).inserted }
            currentPage += 1
            totalPages = page.totalPages
            hasLoaded = true
        } catch {
            guard generation == self.generation, !error.isCancellation else { return }
            errorMessage = error.localizedDescription
        }
    }

    /// Clears results, optionally switching to a different feed.
    func reset(fetcher: Fetcher? = nil) {
        generation += 1
        if let fetcher {
            self.fetcher = fetcher
        }
        items = []
        seenKeys = []
        currentPage = 0
        totalPages = 1
        hasLoaded = false
        isLoading = false
        errorMessage = nil
    }

    func refresh() async {
        reset()
        await loadNextPage()
    }
}

extension PagedResults where Item: Identifiable {
    convenience init(fetcher: @escaping Fetcher) {
        self.init(key: { AnyHashable($0.id) }, fetcher: fetcher)
    }
}
