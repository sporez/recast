import SwiftUI

struct ListDetailView: View {
    let listId: Int
    let title: String
    @State private var results: PagedResults<TMDBListItem>

    let columns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]

    init(listId: Int, title: String) {
        self.listId = listId
        self.title = title
        _results = State(initialValue: ListDetailFeed.results(listId: listId))
    }

    var body: some View {
        ScrollView {
            if results.items.isEmpty {
                PagedResultsPlaceholder(results: results) {
                    ContentUnavailableView("Empty List", systemImage: "tray", description: Text("This list doesn't have any items yet."))
                }
            } else {
                LazyVGrid(columns: columns, spacing: 20) {
                    ForEach(results.items, id: \.listKey) { item in
                        let isMovie = item.mediaTypeOrDefault == "movie"
                        PosterCard(
                            title: item.titleOrName,
                            subtitle: isMovie ? DateUtils.formatMonthDay(item.releaseDate) : nil,
                            posterPath: item.posterPath,
                            voteAverage: item.voteAverage ?? 0,
                            type: isMovie ? .movie : .tv,
                            id: item.id,
                            showRating: true,
                            showMediaType: true
                        )
                    }
                }
                .padding()

                PaginationFooter(results: results)
            }
        }
        .navigationTitle(title)
        .refreshable {
            await results.refresh()
        }
        .task {
            await results.loadFirstPageIfNeeded()
        }
    }
}

extension MediaDestination {
    static func from(_ item: TMDBListItem) -> MediaDestination {
        if item.mediaTypeOrDefault == "movie" {
            return .movie(item.id)
        } else {
            return .tv(item.id)
        }
    }
}
