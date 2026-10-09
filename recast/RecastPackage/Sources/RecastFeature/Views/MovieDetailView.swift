import SwiftUI

struct MovieDetailView: View {
    let id: Int
    @State private var viewModel: MovieDetailViewModel
    @State private var safariURL: URL?
    @Bindable private var settings = SettingsStore.shared
    @State private var showSpoilerSettings = false
    @State private var showWatchProviders = false
    @State private var showLoginSheet = false
    @State private var showListAccessInfo = false
    /// The title moves into the bar once the header has scrolled away
    @State private var showsBarTitle = false
    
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
                    let source = CreditSource(id: movie.id, type: .movie, title: movie.title)
                    DetailHeaderView(
                        title: movie.title,
                        backdropPath: movie.backdropPath,
                        posterPath: movie.posterPath,
                        voteAverage: movie.voteAverage,
                        voteCount: movie.voteCount,
                        metaLine: TitleSummary.movieLine(movie, releaseDate: viewModel.releaseDate, certification: viewModel.certification),
                        genres: movie.genres
                    )

                    if AuthManager.shared.isAuthenticated {
                        YourRatingRow(account: viewModel.account)
                            .padding(.horizontal)
                            .readableWidth()
                            .padding(.top, -12) // Pull it closer to the header
                    }

                    // Lookup first: where to watch, who's in it and who made it, then the rest
                    VStack(alignment: .leading, spacing: 24) {
                        // Unreleased titles have nowhere to watch yet
                        if !DateUtils.isInFuture(viewModel.releaseDate) {
                            WhereToWatchStrip(summary: WatchSummary(result: viewModel.watchProviders?.results[WatchProvidersViewModel.currentRegion]),
                                              region: WatchProvidersViewModel.currentRegion) {
                                showWatchProviders = true
                            }
                        }

                        if !viewModel.cast.isEmpty {
                            VStack(alignment: .leading, spacing: 4) {
                                CastRowView(cast: viewModel.cast, settings: settings.spoilers, source: source)
                                    .padding(.horizontal, -16) // Negate parent padding for scroll
                                SpoilerSettingsButton { showSpoilerSettings = true }
                            }
                        }

                        KeyCrewView(lines: KeyCrew.lines(crew: viewModel.crew), source: source)

                        if let tagline = movie.tagline, !tagline.isEmpty {
                            Text(tagline)
                                .font(.headline.italic())
                                .foregroundStyle(.secondary)
                        }

                        OverviewSection(text: viewModel.overview, isHidden: settings.spoilers.hideSummaries)

                        TrailerButton(video: viewModel.bestTrailer)

                        if !viewModel.galleryVideos.isEmpty {
                            VideoGalleryView(videos: viewModel.galleryVideos)
                                .padding(.horizontal, -16)
                        }

                        if let collection = movie.belongsToCollection {
                            CollectionCard(collection: collection)
                        }

                        if !viewModel.moreLikeThis.isEmpty {
                            MediaSection(title: "More Like This", items: viewModel.moreLikeThis, type: .movie,
                                         endpoint: viewModel.moreLikeThisEndpoint, isCompact: false)
                                .padding(.horizontal, -16)
                        }

                        TitleFactsSection(facts: TitleSummary.movieFacts(movie, releaseDate: viewModel.releaseDate))
                    }
                    .padding(.horizontal)
                    .readableWidth()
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
        // The title names this page in the back-button history; the visible copy only
        // appears once the header has scrolled away
        .navigationTitle(viewModel.movie?.title ?? preview?.title ?? "")
        .navigationBarTitleDisplayMode(.inline)
        .onScrollGeometryChange(for: Bool.self) { geometry in
            geometry.contentOffset.y + geometry.contentInsets.top > 320
        } action: { _, isPastHeader in
            withAnimation(.easeInOut(duration: 0.15)) {
                showsBarTitle = isPastHeader
            }
        }
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text(viewModel.movie?.title ?? preview?.title ?? "")
                    .font(.headline)
                    .lineLimit(1)
                    .opacity(showsBarTitle ? 1 : 0)
                    .accessibilityHidden(!showsBarTitle)
            }
            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: 8) {
                    MediaListMenu(account: viewModel.account,
                                  onLoginRequired: { showLoginSheet = true },
                                  onListAccessRequired: { showListAccessInfo = true })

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
            SignInPromptSheet()
        }
        .listAccessAlert(isPresented: $showListAccessInfo)
        .task {
            await viewModel.load()
            if let movie = viewModel.movie {
                RecentHistoryStore.shared.recordView(RecentItem(kind: .movie, itemID: movie.id, title: movie.title, imagePath: movie.posterPath))
            }
        }
        .accountToasts(viewModel.account)
    }
}
