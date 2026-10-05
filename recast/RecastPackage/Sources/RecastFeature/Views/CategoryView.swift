import SwiftUI

struct CategoryView: View {
    let title: String
    let endpoint: TMDBEndpoint
    @State private var results: PagedResults<MediaItemWrapper>
    
    init(title: String, endpoint: TMDBEndpoint) {
        self.title = title
        self.endpoint = endpoint
        _results = State(initialValue: CategoryFeed.results(for: endpoint))
    }
    
    let columns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]
    
    var body: some View {
        ScrollView {
            if results.items.isEmpty {
                PagedResultsPlaceholder(results: results) {
                    ContentUnavailableView("Nothing Here Yet", systemImage: "film.stack",
                                           description: Text("There are no titles in this list right now."))
                }
            } else {
                LazyVGrid(columns: columns, spacing: 20) {
                    ForEach(results.items) { item in
                        PosterCard(
                            title: item.title,
                            subtitle: item.type == .movie ? DateUtils.formatMonthDay(item.releaseDate) : nil,
                            posterPath: item.posterPath,
                            voteAverage: item.voteAverage,
                            releaseDate: item.releaseDate,
                            type: item.type,
                            id: item.id,
                            showRating: true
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
