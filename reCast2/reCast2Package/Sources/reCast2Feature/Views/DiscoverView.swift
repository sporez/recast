import SwiftUI

struct DiscoverView: View {
    @StateObject private var viewModel = DiscoverViewModel()
    @State private var showingSettings = false
    @AppStorage("isCompactMode") private var isCompactMode = false
    
    var body: some View {
        NavigationStack {
            ZStack {
                // Background
                Color(uiColor: .systemBackground)
                    .ignoresSafeArea()
                
                if viewModel.isLoading {
                    ProgressView()
                        .scaleEffect(1.5)
                } else if let error = viewModel.errorMessage {
                    VStack(spacing: 16) {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.largeTitle)
                            .foregroundStyle(.orange)
                        Text("Something went wrong")
                            .font(.headline)
                        Text(error)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                        Button("Retry") {
                            Task { await viewModel.loadData() }
                        }
                        .buttonStyle(.bordered)
                    }
                    .padding()
                } else {
                    ScrollView {
                        VStack(spacing: 24) {
                            // Popular TV
                            MediaSection(title: "Popular TV Shows", items: viewModel.popularTV, type: .tv, endpoint: .popularTV, isCompact: isCompactMode, showRating: false, showSubtitle: false)
                            
                            // Popular Movies
                            MediaSection(title: "Popular Movies", items: viewModel.popularMovies, type: .movie, endpoint: .popularMovies, isCompact: isCompactMode, showRating: false, showSubtitle: true)
                            
                            // New TV
                            MediaSection(title: "New TV Shows", items: viewModel.newTV, type: .tv, endpoint: .onTheAirTV, isCompact: isCompactMode, showRating: false, showSubtitle: false)
                            
                            // New Movies
                            MediaSection(title: "New Movies", items: viewModel.newMovies, type: .movie, endpoint: .nowPlayingMovies, isCompact: isCompactMode, showRating: false, showSubtitle: true)
                        }
                        .padding(.vertical)
                    }
                    .refreshable {
                        await viewModel.loadData()
                    }
                }
            }
            .navigationTitle("Discover")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink(value: "Search") { // String tag for search
                        Image(systemName: "magnifyingglass")
                            .foregroundStyle(.primary)
                    }
                }
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showingSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                            .foregroundStyle(.primary)
                    }
                }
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
            .navigationDestination(for: String.self) { tag in
                if tag == "Search" {
                    SearchView()
                }
            }
            // Add Generic Category Destination
            .navigationDestination(for: CategoryDestination.self) { dest in
                CategoryView(title: dest.title, endpoint: dest.endpoint)
            }
            .sheet(isPresented: $showingSettings) {
                SettingsView()
            }
        }
        .task {
            await viewModel.loadData()
        }
    }
}

// Helper struct for navigation
struct CategoryDestination: Hashable {
    let title: String
    let endpoint: TMDBEndpoint
}

struct MediaSection<T: MediaItem>: View {
    let title: String
    let items: [T]
    let type: MediaType
    let endpoint: TMDBEndpoint?
    let isCompact: Bool
    let showRating: Bool
    let showSubtitle: Bool
    
    init(title: String, items: [T], type: MediaType, endpoint: TMDBEndpoint? = nil, isCompact: Bool, showRating: Bool = true, showSubtitle: Bool = false) {
        self.title = title
        self.items = items
        self.type = type
        self.endpoint = endpoint
        self.isCompact = isCompact
        self.showRating = showRating
        self.showSubtitle = showSubtitle
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let endpoint = endpoint {
                NavigationLink(value: CategoryDestination(title: title, endpoint: endpoint)) {
                    SectionHeader(title: title)
                }
                .buttonStyle(PlainButtonStyle())
            } else {
                SectionHeader(title: title)
            }
            
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: 16) {
                    ForEach(items) { item in
                        PosterCard(
                            title: item.titleOrName,
                            subtitle: showSubtitle ? DateUtils.formatMonthDay(item.releaseDateOrFirstAirDate) : nil,
                            posterPath: item.posterPath,
                            voteAverage: item.voteAverage,
                            releaseDate: item.releaseDateOrFirstAirDate,
                            type: type,
                            id: item.id,
                            fixedWidth: isCompact ? 100 : 140,
                            showRating: showRating
                        )
                    }
                }
                .padding(.horizontal)
            }
        }
    }
}
