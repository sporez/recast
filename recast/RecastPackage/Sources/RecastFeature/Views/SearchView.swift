import SwiftUI

struct SearchView: View {
    @State private var viewModel = SearchViewModel()
    @FocusState private var isSearchFieldFocused: Bool
    /// Incremented by ContentView when the Search tab is tapped again
    let searchActivationToken: Int

    init(searchActivationToken: Int = 0) {
        self.searchActivationToken = searchActivationToken
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    if viewModel.trimmedQuery.isEmpty {
                        // Suggestions / Default State
                        if viewModel.suggestedCollections.isEmpty {
                             ContentUnavailableView("Search", systemImage: "magnifyingglass", description: Text("Find your favorite movies and TV shows."))
                                .padding(.top, 40)
                        } else {
                            suggestions
                        }
                    } else if viewModel.results.items.isEmpty {
                        if viewModel.isAwaitingResults {
                            HStack {
                                Spacer()
                                ProgressView()
                                Spacer()
                            }
                            .padding(.top, 40)
                        } else if let error = viewModel.results.errorMessage {
                            ContentUnavailableView {
                                Label("Search Failed", systemImage: "exclamationmark.triangle")
                            } description: {
                                Text(error)
                            } actions: {
                                Button("Try Again") {
                                    Task { await viewModel.results.loadNextPage() }
                                }
                                .buttonStyle(.borderedProminent)
                            }
                        } else {
                            ContentUnavailableView.search(text: viewModel.trimmedQuery)
                        }
                    } else {
                        LazyVStack(spacing: 0) {
                            ForEach(viewModel.rowModels()) { row in
                                SearchResultRow(model: row)
                                    .accessibilityIdentifier("search.result")
                                Divider()
                                    .padding(.leading, 70)
                            }
                        }
                        .padding(.horizontal)

                        PaginationFooter(results: viewModel.results)
                    }
                }
                .padding(.vertical)
            }
            .searchable(
                text: $viewModel.query,
                placement: .navigationBarDrawer(displayMode: .always),
                prompt: "Search movies & TV shows"
            )
            .searchScopes($viewModel.scope, activation: .onTextEntry) {
                ForEach(SearchScope.allCases) { scope in
                    Text(scope.title).tag(scope)
                }
            }
            .searchFocused($isSearchFieldFocused)
            .onChange(of: searchActivationToken) {
                isSearchFieldFocused = true
            }
            .task(id: "\(viewModel.scope.rawValue)|\(viewModel.query)") {
                await viewModel.searchCurrentQuery()
            }
            .task {
                await viewModel.loadSuggestionsIfNeeded()
            }
            .task {
                await viewModel.loadGenresIfNeeded()
            }
            .navigationTitle("Search")
            .mediaDestinations()
        }
    }

    private var suggestions: some View {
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
                                case .person:
                                    // Suggestion rows only hold titles
                                    EmptyView()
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
}
