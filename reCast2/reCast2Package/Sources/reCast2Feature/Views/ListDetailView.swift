import SwiftUI

struct ListDetailView: View {
    let listId: Int
    let title: String
    @StateObject private var viewModel: ListDetailViewModel

    let columns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]

    init(listId: Int, title: String) {
        self.listId = listId
        self.title = title
        _viewModel = StateObject(wrappedValue: ListDetailViewModel(listId: listId))
    }

    var body: some View {
        ScrollView {
            if viewModel.isLoading && viewModel.items.isEmpty {
                ProgressView()
                    .frame(maxWidth: .infinity, minHeight: 300)
            } else if viewModel.items.isEmpty && !viewModel.isLoading {
                ContentUnavailableView("Empty List", systemImage: "tray", description: Text("This list doesn't have any items yet."))
            } else {
                LazyVGrid(columns: columns, spacing: 20) {
                    ForEach(viewModel.items) { item in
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
            }
        }
        .navigationTitle(title)
        .task {
            await viewModel.load()
        }
        .navigationDestination(for: MediaDestination.self) { destination in
            switch destination {
            case .movie(let id):
                MovieDetailView(id: id)
            case .tv(let id):
                TVDetailView(id: id)
            case .person(let id):
                PersonDetailView(id: id)
            }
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
