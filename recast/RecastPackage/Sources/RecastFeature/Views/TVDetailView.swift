import SwiftUI

struct TVDetailView: View {
    let id: Int
    @StateObject private var viewModel: TVDetailViewModel
    @ObservedObject private var authManager = AuthManager.shared
    @State private var safariURL: URL?
    @State private var spoilerSettings = SpoilerSettings()
    @State private var showSpoilerSettings = false
    @State private var showWatchProviders = false
    @State private var showRatingSheet = false
    @State private var showLoginSheet = false
    
    init(id: Int) {
        self.id = id
        _viewModel = StateObject(wrappedValue: TVDetailViewModel(id: id))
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
                        releaseDate: show.firstAirDate,
                        runtimeOrSeasons: "\(show.numberOfSeasons ?? 0) Seasons",
                        genres: show.genres
                    )
                    
                    InlineRatingView(
                        rating: viewModel.userRating,
                        onRate: { val in Task { await viewModel.rate(value: val) } },
                        onDelete: { Task { await viewModel.deleteRating() } },
                        onLoginRequired: { showLoginSheet = true }
                    )
                    .padding(.horizontal)
                    .padding(.top, -12)
                    
                    VStack(alignment: .leading, spacing: 24) {
                        if let tagline = show.tagline, !tagline.isEmpty {
                            Text(tagline)
                                .font(.headline.italic())
                                .foregroundStyle(.secondary)
                        }
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Overview")
                                .font(.headline)
                            Text(show.overview)
                                .font(.body)
                                .foregroundStyle(.secondary)
                                .lineSpacing(4)
                                .redacted(reason: spoilerSettings.hideSummaries ? .placeholder : [])
                        }
                        
                        if let trailer = viewModel.bestTrailer, let url = trailer.youtubeURL {
                            Button {
                                safariURL = url
                            } label: {
                                HStack {
                                    Image(systemName: "play.circle.fill")
                                    Text("Watch Trailer")
                                }
                                .font(.headline)
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.blue)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                            }
                        }
                        
                        if !viewModel.videos.isEmpty {
                            VideoGalleryView(videos: viewModel.videos, selectedVideoURL: $safariURL)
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
                                if let creator = viewModel.crew.first(where: { $0.job == "Executive Producer" }) { // Often generic match
                                    InfoRowView(label: "Producer", value: creator.name)
                                }
                            }
                            
                            Spacer()
                            
                            VStack(alignment: .trailing, spacing: 8) {
                                Button {
                                    showWatchProviders = true
                                } label: {
                                    Text("Where to Watch")
                                        .font(.caption.bold())
                                        .foregroundStyle(.white)
                                        .padding(.vertical, 8)
                                        .frame(width: 140)
                                        .background(Color.blue)
                                        .clipShape(RoundedRectangle(cornerRadius: 8))
                                }
                                
                                Button {
                                    showSpoilerSettings = true
                                } label: {
                                    Text("Hide Spoilers")
                                        .font(.caption.bold())
                                        .foregroundStyle(.white)
                                        .padding(.vertical, 8)
                                        .frame(width: 140)
                                        .background(Color.blue)
                                        .clipShape(RoundedRectangle(cornerRadius: 8))
                                }
                            }
                        }
                        
                        // Seasons
                        if let seasons = show.seasons {
                             VStack(alignment: .leading, spacing: 12) {
                                Text("Seasons")
                                    .font(.headline)
                                ScrollView(.horizontal, showsIndicators: false) {
                                    LazyHStack(spacing: 16) {
                                        ForEach(seasons) { season in
                                            NavigationLink(destination: SeasonDetailView(seriesId: show.id, seasonNumber: season.seasonNumber, seriesTitle: show.name, spoilerSettings: spoilerSettings)) {
                                                VStack {
                                                    AsyncImage(url: TMDBConfig.imageURL(path: season.posterPath)) { phase in
                                                        if let image = phase.image {
                                                            image.resizable().aspectRatio(contentMode: .fill)
                                                        } else {
                                                            Rectangle().fill(.gray.opacity(0.3))
                                                        }
                                                    }
                                                    .frame(width: 100, height: 150)
                                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                                                    
                                                    Text(season.name)
                                                        .font(.caption.weight(.medium))
                                                        .lineLimit(1)
                                                        .foregroundStyle(.primary)
                                                    Text("\(season.episodeCount ?? 0) eps")
                                                        .font(.caption2)
                                                        .foregroundStyle(.secondary)
                                                }
                                                .frame(width: 100)
                                            }
                                            .buttonStyle(.plain)
                                        }
                                    }
                                }
                                .padding(.horizontal, -16) // Expand scroll
                            }
                        }
                        
                        if !viewModel.cast.isEmpty {
                            CastRowView(cast: viewModel.cast, settings: spoilerSettings)
                                .padding(.horizontal, -16)
                        }
                        
                        if !viewModel.similar.isEmpty {
                            MediaSection(title: "Similar Shows", items: viewModel.similar, type: .tv, isCompact: false)
                                .padding(.horizontal, -16)
                        }
                    }
                    .padding(.horizontal)
                } else if viewModel.isLoading {
                    ProgressView()
                        .frame(maxWidth: .infinity, minHeight: 300)
                } else if let error = viewModel.error {
                    Text(error)
                        .foregroundStyle(.red)
                        .padding()
                }
            }
            .padding(.bottom, 40)
        }
        .ignoresSafeArea(edges: .top)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: 8) {
                    if authManager.isAuthenticated {
                        Menu {
                            Section {
                                Button {
                                    Task { await viewModel.toggleFavorite() }
                                } label: {
                                    Label(viewModel.isFavorite ? "Remove from Favorites" : "Add to Favorites", systemImage: viewModel.isFavorite ? "heart.fill" : "heart")
                                }

                                Button {
                                    Task { await viewModel.toggleWatchlist() }
                                } label: {
                                    Label(viewModel.isWatchlist ? "Remove from Watch Later" : "Add to Watch Later", systemImage: viewModel.isWatchlist ? "bookmark.fill" : "bookmark")
                                }
                            }

                            if !viewModel.customLists.isEmpty {
                                Section("Custom Lists") {
                                    ForEach(viewModel.customLists) { list in
                                        Button {
                                            Task { await viewModel.toggleListMembership(list) }
                                        } label: {
                                            Label(
                                                viewModel.isInList(list.id) ? "Remove from \(list.name)" : "Add to \(list.name)",
                                                systemImage: viewModel.isInList(list.id) ? "checkmark.circle.fill" : "plus.circle"
                                            )
                                        }
                                    }
                                }
                            }
                        } label: {
                            Image(systemName: viewModel.isInAnyList ? "checkmark.circle.fill" : "plus.circle")
                                .foregroundStyle(.white)
                        }
                    } else {
                        Button {
                            showLoginSheet = true
                        } label: {
                            Image(systemName: "plus.circle")
                                .foregroundStyle(.white)
                        }
                    }

                    Menu {
                        ShareLink(item: URL(string: "https://www.themoviedb.org/tv/\(id)")!) {
                            Label("Share", systemImage: "square.and.arrow.up")
                        }

                        Divider()

                        if let show = viewModel.show {
                            if let imdbId = show.imdbId {
                                Button {
                                    safariURL = URL(string: "https://www.imdb.com/title/\(imdbId)/awards")
                                } label: {
                                    Label("Awards", systemImage: "trophy")
                                }

                                Button {
                                    safariURL = URL(string: "https://www.imdb.com/title/\(imdbId)/parentalguide")
                                } label: {
                                    Label("Parental Guidance", systemImage: "exclamationmark.shield")
                                }

                                Button {
                                    safariURL = URL(string: "https://www.imdb.com/title/\(imdbId)/technical")
                                } label: {
                                    Label("Technical Details", systemImage: "gearshape.2")
                                }
                            }

                            Button {
                                safariURL = URL(string: "https://en.wikipedia.org/wiki/Special:Search?search=\(show.name.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")")
                            } label: {
                                Label("Wikipedia", systemImage: "book")
                            }

                            if let homepage = show.homepage, let url = URL(string: homepage) {
                                Button {
                                    safariURL = url
                                } label: {
                                    Label("Website", systemImage: "safari")
                                }
                            }
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                            .foregroundStyle(.white)
                    }
                }
            }
        }
        .sheet(item: $safariURL) { url in
            SafariView(url: url)
                .ignoresSafeArea()
        }
        .sheet(isPresented: $showSpoilerSettings) {
            SpoilerSettingsView(title: viewModel.show?.name ?? "TV Show", settings: $spoilerSettings)
        }
        .sheet(isPresented: $showWatchProviders) {
            WatchProvidersView(id: id, type: .tv, title: viewModel.show?.name ?? "", posterPath: viewModel.show?.posterPath)
        }
        .sheet(isPresented: $showLoginSheet) {
            AccountView()
        }
        .task {
            spoilerSettings = SpoilerSettings.load()
            await viewModel.load()
        }
        .onChange(of: spoilerSettings) { _, newValue in
            newValue.save()
        }
        .overlay(alignment: .top) {
            if let msg = viewModel.successMessage {
                Text(msg)
                    .font(.subheadline.bold())
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(.ultraThinMaterial)
                    .clipShape(Capsule())
                    .padding(.top, 100)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .onAppear {
                        Task {
                            try? await Task.sleep(nanoseconds: 2_000_000_000)
                            viewModel.successMessage = nil
                        }
                    }
            }
        }
        .animation(.spring(), value: viewModel.successMessage)
    }
}
