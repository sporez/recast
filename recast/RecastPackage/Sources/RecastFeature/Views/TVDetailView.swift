import SwiftUI

struct TVDetailView: View {
    let id: Int
    @State private var viewModel: TVDetailViewModel
    @State private var safariURL: URL?
    @Bindable private var settings = SettingsStore.shared
    @State private var showSpoilerSettings = false
    @State private var showWatchProviders = false
    @State private var showLoginSheet = false
    /// Season the strip is scrolled to; ongoing shows start at the newest aired season
    @State private var seasonScrollID: Int?
    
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
                    DetailHeaderView(
                        title: show.name,
                        backdropPath: show.backdropPath,
                        posterPath: show.posterPath,
                        voteAverage: show.voteAverage,
                        voteCount: show.voteCount,
                        releaseDate: show.firstAirDate,
                        runtimeOrSeasons: MediaFormat.seasonCount(show.numberOfSeasons),
                        genres: show.genres
                    )
                    
                    if AuthManager.shared.isAuthenticated {
                        YourRatingRow(account: viewModel.account)
                            .padding(.horizontal)
                            .padding(.top, -12) // Pull it closer to the header
                    }
                    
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

                        if let tagline = show.tagline, !tagline.isEmpty {
                            Text(tagline)
                                .font(.headline.italic())
                                .foregroundStyle(.secondary)
                        }
                        
                        OverviewSection(text: show.overview, isHidden: settings.spoilers.hideSummaries)
                        
                        TrailerButton(video: viewModel.bestTrailer)
                        
                        if !viewModel.galleryVideos.isEmpty {
                            VideoGalleryView(videos: viewModel.galleryVideos)
                                .padding(.horizontal, -16)
                        }
                        
                        HStack(alignment: .bottom) {
                            VStack(alignment: .leading, spacing: 12) {
                                if let status = show.status {
                                    InfoRowView(label: "Status", value: status)
                                }
                                if let episodes = show.numberOfEpisodes {
                                    InfoRowView(label: "Episodes", value: "\(episodes)")
                                }
                            }
                            
                            Spacer()
                            
                            DetailActionButtons(onHideSpoilers: { showSpoilerSettings = true })
                        }
                        
                        // Seasons
                        if let seasons = show.seasons {
                             VStack(alignment: .leading, spacing: 12) {
                                Text("Seasons")
                                    .font(.headline)
                                ScrollView(.horizontal, showsIndicators: false) {
                                    LazyHStack(spacing: 16) {
                                        ForEach(seasons.displayOrder) { season in
                                            NavigationLink(destination: SeasonDetailView(seriesId: show.id, seasonNumber: season.seasonNumber, seriesTitle: show.name)) {
                                                VStack {
                                                    CachedAsyncImage(url: TMDBConfig.imageURL(path: season.posterPath)) { image in
                                                        image.resizable().aspectRatio(contentMode: .fill)
                                                    } placeholder: {
                                                        Rectangle().fill(.gray.opacity(0.3))
                                                    }
                                                    .frame(width: 100, height: 150)
                                                    .background(.quaternary)
                                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                                                    
                                                    Text(season.name)
                                                        .font(.caption.weight(.medium))
                                                        .lineLimit(1)
                                                        .foregroundStyle(.primary)
                                                    if let episodes = MediaFormat.episodeCount(season.episodeCount) {
                                                        Text(episodes)
                                                            .font(.caption2)
                                                            .foregroundStyle(.secondary)
                                                    }
                                                }
                                                .frame(width: 100)
                                                .accessibilityElement(children: .ignore)
                                                .accessibilityLabel([season.name, season.episodeCount.flatMap { $0 > 0 ? "\($0) episodes" : nil }]
                                                    .compactMap { $0 }.joined(separator: ", "))
                                            }
                                            .buttonStyle(.plain)
                                            .accessibilityIdentifier("season.card")
                                        }
                                    }
                                    .padding(.horizontal) // Line up with the heading, like the cast row
                                    .scrollTargetLayout()
                                }
                                .scrollPosition(id: $seasonScrollID, anchor: .leading)
                                .padding(.horizontal, -16) // Expand scroll
                                .onAppear {
                                    if show.isOngoing, seasonScrollID == nil {
                                        seasonScrollID = seasons.latestAired()?.id
                                    }
                                }
                            }
                        }
                        
                        KeyCrewView(lines: KeyCrew.lines(crew: [], creators: show.createdBy ?? []),
                                    source: CreditSource(id: show.id, type: .tv, title: show.name))

                        if !viewModel.cast.isEmpty {
                            CastRowView(cast: viewModel.cast, settings: settings.spoilers,
                                        source: CreditSource(id: show.id, type: .tv, title: show.name))
                                .padding(.horizontal, -16)
                        }
                        
                        if !viewModel.moreLikeThis.isEmpty {
                            MediaSection(title: "More Like This", items: viewModel.moreLikeThis, type: .tv,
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
            AccountView()
        }
        .task {
            await viewModel.load()
            if let show = viewModel.show {
                RecentHistoryStore.shared.recordView(RecentItem(kind: .tv, itemID: show.id, title: show.name, imagePath: show.posterPath))
            }
        }
        .accountToasts(viewModel.account)
    }
}
