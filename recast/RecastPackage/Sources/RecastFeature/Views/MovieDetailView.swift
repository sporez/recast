import SwiftUI

struct MovieDetailView: View {
    let id: Int
    @State private var viewModel: MovieDetailViewModel
    @State private var safariURL: URL?
    @Bindable private var settings = SettingsStore.shared
    @State private var showSpoilerSettings = false
    @State private var showWatchProviders = false
    @State private var showLoginSheet = false
    
    /// The tapped card's title and artwork, shown while the details load
    let preview: MediaPreview?

    init(id: Int, preview: MediaPreview? = nil) {
        self.id = id
        self.preview = preview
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
                        voteCount: movie.voteCount,
                        releaseDate: movie.releaseDate,
                        runtimeOrSeasons: MediaFormat.runtime(minutes: movie.runtime),
                        genres: movie.genres
                    )
                    
                    if AuthManager.shared.isAuthenticated {
                        YourRatingRow(account: viewModel.account)
                            .padding(.horizontal)
                            .padding(.top, -12) // Pull it closer to the header
                    }
                    
                    VStack(alignment: .leading, spacing: 24) {
                        // Unreleased titles have nowhere to watch yet
                        if !DateUtils.isInFuture(movie.releaseDate) {
                            WhereToWatchStrip(summary: WatchSummary(result: viewModel.watchProviders?.results[WatchProvidersViewModel.currentRegion]),
                                              region: WatchProvidersViewModel.currentRegion) {
                                showWatchProviders = true
                            }
                        }

                        // Tagline
                        if let tagline = movie.tagline, !tagline.isEmpty {
                            Text(tagline)
                                .font(.headline.italic())
                                .foregroundStyle(.secondary)
                        }
                        
                        OverviewSection(text: movie.overview, isHidden: settings.spoilers.hideSummaries)
                        
                        TrailerButton(video: viewModel.bestTrailer)
                        
                        // Video Gallery
                        if !viewModel.galleryVideos.isEmpty {
                            VideoGalleryView(videos: viewModel.galleryVideos)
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
                            }
                            
                            Spacer()
                            
                            DetailActionButtons(onHideSpoilers: { showSpoilerSettings = true })
                        }
                        
                        KeyCrewView(lines: KeyCrew.lines(crew: viewModel.crew),
                                    source: CreditSource(id: movie.id, type: .movie, title: movie.title))

                        // Cast
                        if !viewModel.cast.isEmpty {
                            CastRowView(cast: viewModel.cast, settings: settings.spoilers,
                                        source: CreditSource(id: movie.id, type: .movie, title: movie.title))
                                .padding(.horizontal, -16) // Negate parent padding for scroll
                        }
                        
                        if let collection = movie.belongsToCollection {
                            CollectionCard(collection: collection)
                        }

                        if !viewModel.moreLikeThis.isEmpty {
                            MediaSection(title: "More Like This", items: viewModel.moreLikeThis, type: .movie,
                                         endpoint: viewModel.moreLikeThisEndpoint, isCompact: false)
                                .padding(.horizontal, -16)
                        }
                    }
                    .padding(.horizontal)
                } else if let error = viewModel.loadError {
                    DetailLoadErrorView(message: error) {
                        Task { await viewModel.load() }
                    }
                } else {
                    if let preview {
                        DetailHeaderView(preview: preview)
                    }
                    ProgressView()
                        .frame(maxWidth: .infinity, minHeight: preview == nil ? 300 : 120)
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
        .safariSheet(url: $safariURL)
        .sheet(isPresented: $showSpoilerSettings) {
            SpoilerSettingsView(title: viewModel.movie?.title ?? "Movie", settings: $settings.spoilers)
        }
        .sheet(isPresented: $showWatchProviders) {
            WatchProvidersView(id: id, type: .movie, title: viewModel.movie?.title ?? "", posterPath: viewModel.movie?.posterPath,
                               preloaded: viewModel.watchProviders)
        }
        .sheet(isPresented: $showLoginSheet) {
            AccountView()
        }
        .task {
            await viewModel.load()
            if let movie = viewModel.movie {
                RecentHistoryStore.shared.recordView(RecentItem(kind: .movie, itemID: movie.id, title: movie.title, imagePath: movie.posterPath))
            }
        }
        .accountToasts(viewModel.account)
    }
    
    private func formatCurrency(_ value: Int) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.maximumFractionDigits = 0
        return formatter.string(from: NSNumber(value: value)) ?? "$0"
    }
}
