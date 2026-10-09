import SwiftUI

struct TVDetailView: View {
    let id: Int
    @State private var viewModel: TVDetailViewModel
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
        _viewModel = State(initialValue: TVDetailViewModel(id: id))
    }
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                if let show = viewModel.show {
                    let source = CreditSource(id: show.id, type: .tv, title: show.name)
                    DetailHeaderView(
                        title: show.name,
                        backdropPath: show.backdropPath,
                        posterPath: show.posterPath,
                        voteAverage: show.voteAverage,
                        voteCount: show.voteCount,
                        metaLine: TitleSummary.tvLine(show, contentRating: viewModel.contentRating),
                        genres: show.genres
                    )

                    if AuthManager.shared.isAuthenticated {
                        YourRatingRow(account: viewModel.account)
                            .padding(.horizontal)
                            .readableWidth()
                            .padding(.top, -12) // Pull it closer to the header
                    }

                    // Lookup first: where to watch, what's next, who's in it and who made it
                    VStack(alignment: .leading, spacing: 24) {
                        // Unreleased titles have nowhere to watch yet
                        if !DateUtils.isInFuture(show.firstAirDate) {
                            WhereToWatchStrip(summary: WatchSummary(result: viewModel.watchProviders?.results[WatchProvidersViewModel.currentRegion]),
                                              region: WatchProvidersViewModel.currentRegion) {
                                showWatchProviders = true
                            }
                        }

                        if let airing = EpisodeAiringInfo(show: show, hidesEpisodeTitles: settings.spoilers.hideEpisodeTitles) {
                            NextEpisodeRow(info: airing)
                        }

                        if !viewModel.cast.isEmpty {
                            VStack(alignment: .leading, spacing: 4) {
                                CastRowView(cast: viewModel.cast, settings: settings.spoilers, source: source)
                                    .padding(.horizontal, -16)
                                SpoilerSettingsButton { showSpoilerSettings = true }
                            }
                        }

                        KeyCrewView(lines: KeyCrew.lines(crew: [], creators: show.createdBy ?? []), source: source)

                        if let tagline = show.tagline, !tagline.isEmpty {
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

                        if let seasons = show.seasons, !seasons.isEmpty {
                            SeasonsStrip(show: show, seasons: seasons)
                        }

                        if !viewModel.moreLikeThis.isEmpty {
                            MediaSection(title: "More Like This", items: viewModel.moreLikeThis, type: .tv,
                                         endpoint: viewModel.moreLikeThisEndpoint, isCompact: false)
                                .padding(.horizontal, -16)
                        }

                        TitleFactsSection(facts: TitleSummary.tvFacts(show))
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
        .navigationTitle(viewModel.show?.name ?? preview?.title ?? "")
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
                Text(viewModel.show?.name ?? preview?.title ?? "")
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
                        mediaType: .tv,
                        id: id,
                        title: viewModel.show?.name,
                        imdbId: viewModel.show?.imdbId,
                        homepage: viewModel.show?.homepage,
                        selectedURL: $safariURL
                    )
                }
            }
        }
        .safariSheet(url: $safariURL)
        .sheet(isPresented: $showSpoilerSettings) {
            SpoilerSettingsView(title: viewModel.show?.name ?? "TV Show", settings: $settings.spoilers)
        }
        .sheet(isPresented: $showWatchProviders) {
            WatchProvidersView(id: id, type: .tv, title: viewModel.show?.name ?? "", posterPath: viewModel.show?.posterPath,
                               preloaded: viewModel.watchProviders)
        }
        .sheet(isPresented: $showLoginSheet) {
            SignInPromptSheet()
        }
        .listAccessAlert(isPresented: $showListAccessInfo)
        .task {
            await viewModel.load()
            if let show = viewModel.show {
                RecentHistoryStore.shared.recordView(RecentItem(kind: .tv, itemID: show.id, title: show.name, imagePath: show.posterPath))
            }
        }
        .accountToasts(viewModel.account)
    }
}
