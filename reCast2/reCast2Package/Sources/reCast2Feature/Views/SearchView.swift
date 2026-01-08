import SwiftUI

struct SearchView: View {
    @StateObject private var viewModel = SearchViewModel()
    
    let columns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    if viewModel.isLoading {
                        HStack {
                            Spacer()
                            ProgressView()
                            Spacer()
                        }
                        .padding(.top, 40)
                    } else if viewModel.results.isEmpty && !viewModel.query.isEmpty {
                        ContentUnavailableView.search(text: viewModel.query)
                    } else if viewModel.results.isEmpty {
                        // Suggestions / Default State
                        if viewModel.suggestedCollections.isEmpty {
                             ContentUnavailableView("Search", systemImage: "magnifyingglass", description: Text("Find your favorite movies and TV shows."))
                                .padding(.top, 40)
                        } else {
                            LazyVStack(spacing: 32) {
                                ForEach(viewModel.suggestedCollections) { collection in
                                    VStack(alignment: .leading, spacing: 12) {
                                        Text(collection.title)
                                            .font(.title3.weight(.bold))
                                            .padding(.horizontal)
                                        
                                        ScrollView(.horizontal, showsIndicators: false) {
                                            HStack(spacing: 16) {
                                                ForEach(collection.items) { item in
                                                    switch item {
                                                    case .movie(let movie):
                                                        BackdropCard(
                                                            title: movie.title,
                                                            backdropPath: movie.backdropPath,
                                                            posterPath: movie.posterPath,
                                                            voteAverage: movie.voteAverage,
                                                            releaseDate: movie.releaseDate,
                                                            id: movie.id,
                                                            type: .movie
                                                        )
                                                    case .tv(let show):
                                                        BackdropCard(
                                                            title: show.name,
                                                            backdropPath: show.backdropPath,
                                                            posterPath: show.posterPath,
                                                            voteAverage: show.voteAverage,
                                                            releaseDate: show.firstAirDate,
                                                            id: show.id,
                                                            type: .tv
                                                        )
                                                    }
                                                }
                                            }
                                            .padding(.horizontal)
                                            .padding(.bottom, 8) // Add some padding for shadow
                                        }
                                    }
                                }
                            }
                            .padding(.top, 10)
                        }
                    } else {
                        LazyVGrid(columns: columns, spacing: 20) {
                            ForEach(viewModel.results) { item in
                                switch item {
                                case .movie(let movie):
                                    PosterCard(
                                        title: movie.title,
                                        subtitle: nil,
                                        posterPath: movie.posterPath,
                                        voteAverage: movie.voteAverage,
                                        releaseDate: movie.releaseDate,
                                        type: .movie,
                                        id: movie.id,
                                        showRating: true
                                    )
                                case .tv(let show):
                                    PosterCard(
                                        title: show.name,
                                        subtitle: nil,
                                        posterPath: show.posterPath,
                                        voteAverage: show.voteAverage,
                                        releaseDate: show.firstAirDate,
                                        type: .tv,
                                        id: show.id,
                                        showRating: true
                                    )
                                }
                            }
                        }
                        .padding(.horizontal)
                    }
                }
                .padding(.vertical)
            }
            .searchable(text: $viewModel.query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search movies & TV shows")
            .onChange(of: viewModel.query) { _, _ in
                Task {
                    await viewModel.search()
                }
            }
            .onAppear {
                Task {
                    await viewModel.loadSuggestions()
                }
            }
            .navigationTitle("Search")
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
}