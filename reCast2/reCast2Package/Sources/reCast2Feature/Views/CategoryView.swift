import SwiftUI

struct CategoryView: View {
    let title: String
    let endpoint: TMDBEndpoint
    @StateObject private var viewModel: CategoryViewModel
    
    init(title: String, endpoint: TMDBEndpoint) {
        self.title = title
        self.endpoint = endpoint
        _viewModel = StateObject(wrappedValue: CategoryViewModel(endpoint: endpoint))
    }
    
    let columns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]
    
    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 20) {
                ForEach(viewModel.items) { item in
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
            
            if viewModel.isLoading {
                ProgressView()
                    .padding()
            }
        }
        .navigationTitle(title)
        .task {
            await viewModel.load()
        }
    }
}
