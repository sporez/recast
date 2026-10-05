import SwiftUI

struct MovieDetailView: View {
    let id: Int
    @State private var viewModel: MovieDetailViewModel
    @State private var safariURL: URL?
    @Bindable private var settings = SettingsStore.shared
    @State private var showSpoilerSettings = false
    @State private var showWatchProviders = false
    @State private var showLoginSheet = false
    
    init(id: Int) {
        self.id = id
        _viewModel = State(initialValue: MovieDetailViewModel(id: id))
    }
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                if let movie = viewModel.movie {
                    DetailHeaderView(
                        title: movie.title,
                        backdropPath: movie.backdropPath,
                        posterPath: movie.posterPath,
                        voteAverage: movie.voteAverage,
                        releaseDate: movie.releaseDate,
                        runtimeOrSeasons: formatRuntime(movie.runtime),
                        genres: movie.genres
                    )
                    
                    InlineRatingView(
                        rating: viewModel.account.userRating,
                        onRate: { val in Task { await viewModel.account.rate(value: val) } },
                        onDelete: { Task { await viewModel.account.deleteRating() } },
                        onLoginRequired: { showLoginSheet = true }
                    )
                    .padding(.horizontal)
                    .padding(.top, -12) // Pull it closer to the header
                    
                    VStack(alignment: .leading, spacing: 24) {
                        // Tagline
                        if let tagline = movie.tagline, !tagline.isEmpty {
                            Text(tagline)
                                .font(.headline.italic())
                                .foregroundStyle(.secondary)
                        }
                        
                        OverviewSection(text: movie.overview, isHidden: settings.spoilers.hideSummaries)
                        
                        TrailerButton(video: viewModel.bestTrailer, selectedURL: $safariURL)
                        
                        // Video Gallery
                        if !viewModel.videos.isEmpty {
                            VideoGalleryView(videos: viewModel.videos, selectedVideoURL: $safariURL)
                                .padding(.horizontal, -16)
                        }
                        
                        // Info Grid
                        HStack(alignment: .bottom) {
                            VStack(alignment: .leading, spacing: 12) {
                                if let status = movie.status {
                                    InfoRowView(label: "Status", value: status)
                                }
                                if let budget = movie.budget, budget > 0 {
                                    InfoRowView(label: "Budget", value: formatCurrency(budget))
                                }
                                if let revenue = movie.revenue, revenue > 0 {
                                    InfoRowView(label: "Revenue", value: formatCurrency(revenue))
                                }
                                // Director
                                if let director = viewModel.crew.first(where: { $0.job == "Director" }) {
                                    InfoRowView(label: "Director", value: director.name)
                                }
                            }
                            
                            Spacer()
                            
                            DetailActionButtons(
                                onWhereToWatch: { showWatchProviders = true },
                                onHideSpoilers: { showSpoilerSettings = true }
                            )
                        }
                        
                        // Cast
                        if !viewModel.cast.isEmpty {
                            CastRowView(cast: viewModel.cast, settings: settings.spoilers)
                                .padding(.horizontal, -16) // Negate parent padding for scroll
                        }
                        
                        // Similar
                        if !viewModel.similar.isEmpty {
                            MediaSection(title: "Similar Movies", items: viewModel.similar, type: .movie, isCompact: false)
                                .padding(.horizontal, -16)
                        }
                    }
                    .padding(.horizontal)
                } else if viewModel.isLoading {
                    ProgressView()
                        .frame(maxWidth: .infinity, minHeight: 300)
                } else if let error = viewModel.loadError {
                    DetailLoadErrorView(message: error) {
                        Task { await viewModel.load() }
                    }
                }
            }
            .padding(.bottom, 40)
        }
        .ignoresSafeArea(edges: .top)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: 8) {
                    MediaListMenu(account: viewModel.account) {
                        showLoginSheet = true
                    }

                    ExternalLinksMenu(
                        mediaType: .movie,
                        id: id,
                        title: viewModel.movie?.title,
                        imdbId: viewModel.movie?.imdbId,
                        homepage: viewModel.movie?.homepage,
                        selectedURL: $safariURL
                    )
                }
            }
        }
        .sheet(item: $safariURL) { url in
            SafariView(url: url)
                .ignoresSafeArea()
        }
        .sheet(isPresented: $showSpoilerSettings) {
            SpoilerSettingsView(title: viewModel.movie?.title ?? "Movie", settings: $settings.spoilers)
        }
        .sheet(isPresented: $showWatchProviders) {
            WatchProvidersView(id: id, type: .movie, title: viewModel.movie?.title ?? "", posterPath: viewModel.movie?.posterPath)
        }
        .sheet(isPresented: $showLoginSheet) {
            AccountView()
        }
        .task {
            await viewModel.load()
        }
        .accountToasts(viewModel.account)
    }
    
    private func formatRuntime(_ minutes: Int?) -> String {
        guard let minutes = minutes else { return "N/A" }
        let h = minutes / 60
        let m = minutes % 60
        return "\(h)h \(m)m"
    }
    
    private func formatCurrency(_ value: Int) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.maximumFractionDigits = 0
        return formatter.string(from: NSNumber(value: value)) ?? "$0"
    }
}
