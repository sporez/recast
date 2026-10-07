import Foundation

extension TMDBListItem {
    /// Lists can hold a movie and a TV show with the same numeric id
    var listKey: String {
        "\(mediaTypeOrDefault)-\(id)"
    }
}

/// Builds the paginated feed for a custom list's contents.
enum ListDetailFeed {
    @MainActor static func results(listId: Int, sort: ListSortOrder = .newestAdded,
                                   client: any TMDBClient = TMDBService.shared) -> PagedResults<TMDBListItem> {
        PagedResults(key: { AnyHashable($0.listKey) }) { page in
            let response: TMDBListDetail = try await client.fetch(.v4ListDetails(listId: listId, sortBy: sort.v4SortBy).page(page))
            return .init(items: response.results, totalPages: response.totalPages)
        }
    }
}
