import SwiftUI

struct MovieDetailView: View {
    let id: Int
    @StateObject private var viewModel: MovieDetailViewModel
    @ObservedObject private var authManager = AuthManager.shared
    @State private var safariURL: URL?
    @State private var spoilerSettings = SpoilerSettings()
    @State private var showSpoilerSettings = false
    @State private var showWatchProviders = false
    @State private var showRatingSheet = false
    @State private var showLoginSheet = false
    
    init(id: Int) {
        self.id = id
        _viewModel = StateObject(wrappedValue: MovieDetailViewModel(id: id))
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
                        rating: viewModel.userRating,
                        onRate: { val in Task { await viewModel.rate(value: val) } },
                        onDelete: { Task { await viewModel.deleteRating() } },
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
                        
                        // Overview
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Overview")
                                .font(.headline)
                            Text(movie.overview)
                                .font(.body)
                                .foregroundStyle(.secondary)
                                .lineSpacing(4)
                                .redacted(reason: spoilerSettings.hideSummaries ? .placeholder : [])
                        }
                        
                        // Trailers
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
                        
                        // Cast
                        if !viewModel.cast.isEmpty {
                            CastRowView(cast: viewModel.cast, settings: spoilerSettings)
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
                        ShareLink(item: URL(string: "https://www.themoviedb.org/movie/\(id)")!) {
                            Label("Share", systemImage: "square.and.arrow.up")
                        }

                        Divider()

                        if let movie = viewModel.movie {
                            if let imdbId = movie.imdbId {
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
                                safariURL = URL(string: "https://en.wikipedia.org/wiki/Special:Search?search=\(movie.title.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")")
                            } label: {
                                Label("Wikipedia", systemImage: "book")
                            }

                            if let homepage = movie.homepage, let url = URL(string: homepage) {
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
            SpoilerSettingsView(title: viewModel.movie?.title ?? "Movie", settings: $spoilerSettings)
        }
        .sheet(isPresented: $showWatchProviders) {
            WatchProvidersView(id: id, type: .movie, title: viewModel.movie?.title ?? "", posterPath: viewModel.movie?.posterPath)
        }
        .sheet(isPresented: $showRatingSheet) {
            RatingSheet(title: viewModel.movie?.title ?? "Movie", currentRating: viewModel.userRating) { rating in
                Task { await viewModel.rate(value: rating) }
            }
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

// Helper to make URL Identifiable for sheet
extension URL: Identifiable {
    public var id: String { absoluteString }
}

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



struct SettingsView: View {
    @AppStorage("isCompactMode") private var isCompactMode = false
    @State private var discoverSettings: DiscoverSettings = DiscoverSettings.load()
    @State private var customLists: [TMDBList] = []
    @State private var isLoadingCustomLists = false
    @StateObject private var authManager = AuthManager.shared
    @Environment(\.dismiss) var dismiss
    @State private var showAdvancedSettings = false
    @State private var cacheConfig = CacheConfiguration.load()
    @State private var cacheSize: (memory: Int, disk: Int) = (0, 0)
    @State private var cacheStats = CacheService.CacheStats()
    @State private var showClearCacheAlert = false
    @State private var reorderTrigger = 0
    @State private var apiBaseURL: String = TMDBConfig.apiBaseURL

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Compact View", isOn: $isCompactMode)
                } header: {
                    Text("Appearance")
                }

                Section {
                    Toggle("Show Dates on Movies", isOn: Binding(
                        get: { discoverSettings.showMovieDates },
                        set: { discoverSettings.showMovieDates = $0; discoverSettings.save() }
                    ))
                    Toggle("Show Dates on TV Shows", isOn: Binding(
                        get: { discoverSettings.showTVDates },
                        set: { discoverSettings.showTVDates = $0; discoverSettings.save() }
                    ))
                    Toggle("Show Ratings on Movies", isOn: Binding(
                        get: { discoverSettings.showMovieRatings },
                        set: { discoverSettings.showMovieRatings = $0; discoverSettings.save() }
                    ))
                    Toggle("Show Ratings on TV Shows", isOn: Binding(
                        get: { discoverSettings.showTVRatings },
                        set: { discoverSettings.showTVRatings = $0; discoverSettings.save() }
                    ))
                } header: {
                    Text("Display Options")
                }

                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Upcoming Popularity Threshold")
                            Spacer()
                            Text("\(Int(discoverSettings.upcomingPopularityThreshold))")
                                .foregroundStyle(.secondary)
                        }
                        
                        Slider(
                            value: Binding(
                                get: { discoverSettings.upcomingPopularityThreshold },
                                set: { discoverSettings.upcomingPopularityThreshold = $0; discoverSettings.save() }
                            ),
                            in: 0...100,
                            step: 1
                        ) {
                            Text("Popularity Threshold")
                        } minimumValueLabel: {
                            Text("0")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        } maximumValueLabel: {
                            Text("100")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                } header: {
                    Text("Content Filtering")
                } footer: {
                    Text("Filter out obscure upcoming movies and TV shows. Higher values show only more popular content.")
                }

                Section {
                    Button {
                        showAdvancedSettings.toggle()
                    } label: {
                        HStack {
                            Text("Advanced")
                            Spacer()
                            Image(systemName: showAdvancedSettings ? "chevron.down" : "chevron.right")
                                .foregroundStyle(.secondary)
                                .font(.caption)
                        }
                    }
                    .foregroundStyle(.primary)

                    if showAdvancedSettings {
                        // Cache Stats
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Cache Performance")
                                .font(.caption)
                                .foregroundStyle(.secondary)

                            HStack {
                                Text("Hit Rate")
                                Spacer()
                                Text("\(Int(cacheStats.hitRate * 100))%")
                                    .foregroundStyle(.secondary)
                            }

                            HStack {
                                Text("Memory")
                                Spacer()
                                Text(ByteCountFormatter.string(fromByteCount: Int64(cacheSize.memory), countStyle: .memory))
                                    .foregroundStyle(.secondary)
                            }

                            HStack {
                                Text("Disk")
                                Spacer()
                                Text(ByteCountFormatter.string(fromByteCount: Int64(cacheSize.disk), countStyle: .file))
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .font(.subheadline)

                        // Cache TTL Settings
                        Group {
                            TimeIntervalPicker(
                                title: "Trending Lists",
                                value: Binding(
                                    get: { cacheConfig.trendingTTL },
                                    set: { cacheConfig.trendingTTL = $0; saveCacheConfig() }
                                )
                            )

                            TimeIntervalPicker(
                                title: "Popular Lists",
                                value: Binding(
                                    get: { cacheConfig.popularTTL },
                                    set: { cacheConfig.popularTTL = $0; saveCacheConfig() }
                                )
                            )

                            TimeIntervalPicker(
                                title: "Discover Lists",
                                value: Binding(
                                    get: { cacheConfig.discoverTTL },
                                    set: { cacheConfig.discoverTTL = $0; saveCacheConfig() }
                                )
                            )

                            TimeIntervalPicker(
                                title: "Details",
                                value: Binding(
                                    get: { cacheConfig.detailsTTL },
                                    set: { cacheConfig.detailsTTL = $0; saveCacheConfig() }
                                )
                            )

                            TimeIntervalPicker(
                                title: "Search",
                                value: Binding(
                                    get: { cacheConfig.searchTTL },
                                    set: { cacheConfig.searchTTL = $0; saveCacheConfig() }
                                )
                            )

                            TimeIntervalPicker(
                                title: "User Lists",
                                value: Binding(
                                    get: { cacheConfig.userTTL },
                                    set: { cacheConfig.userTTL = $0; saveCacheConfig() }
                                )
                            )
                        }

                        Button(role: .destructive) {
                            showClearCacheAlert = true
                        } label: {
                            HStack {
                                Image(systemName: "trash")
                                Text("Clear All Cache")
                            }
                        }

                        HStack {
                            Text("API Endpoint")
                            Spacer()
                            TextField("https://api.themoviedb.org", text: $apiBaseURL)
                                .multilineTextAlignment(.trailing)
                                .autocorrectionDisabled()
                                .textInputAutocapitalization(.never)
                                .foregroundStyle(.secondary)
                                .onChange(of: apiBaseURL) { _, newValue in
                                    TMDBConfig.apiBaseURL = newValue
                                }
                        }
                    }
                }

                                Section {

                                    ForEach(discoverSettings.allItemsOrdered(customLists: customLists)) { item in

                                        switch item {

                                        case .standard(let def):

                                            DiscoverListRow(

                                                list: def,

                                                isEnabled: discoverSettings.isEnabled(def.id),

                                                dateRange: discoverSettings.dateRange(for: def.id),

                                                onToggle: {

                                                    discoverSettings.toggle(def.id)

                                                    discoverSettings.save()

                                                },

                                                onDateRangeChange: { newRange in

                                                    discoverSettings.setDateRange(newRange, for: def.id)

                                                    discoverSettings.save()

                                                }

                                            )

                                        case .custom(let list):

                                            CustomListRow(

                                                list: list,

                                                isEnabled: discoverSettings.isCustomListEnabled(list.id),

                                                onToggle: {

                                                    discoverSettings.toggleCustomList(list.id)

                                                    discoverSettings.save()

                                                }

                                            )

                                        }

                                    }

                                    .onMove { from, to in
                                        discoverSettings.move(fromOffsets: from, toOffset: to)
                                        discoverSettings.save()
                                        reorderTrigger += 1
                                    }
                                    .sensoryFeedback(.impact(weight: .medium), trigger: reorderTrigger)

                                } header: {

                                    Text("Lists")

                                } footer: {

                                    Text("Toggle lists on/off, drag to reorder, and tap the calendar icon to adjust date ranges.")

                                }

                                .environment(\.editMode, .constant(.active))

                
            }
            .navigationTitle("Settings")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .task {
                await loadCustomLists()
                await loadCacheStats()
            }
            .alert("Clear Cache", isPresented: $showClearCacheAlert) {
                Button("Cancel", role: .cancel) {}
                Button("Clear", role: .destructive) {
                    Task {
                        await TMDBService.shared.clearAllCache()
                        await loadCacheStats()
                    }
                }
            } message: {
                Text("This will clear all cached API responses and images. The app will reload data from TMDB.")
            }
        }
    }

    private func loadCustomLists() async {
        guard let v4AccountId = authManager.v4AccountId else { return }
        isLoadingCustomLists = true

        do {
            let response: TMDBListResponse = try await TMDBService.shared.fetch(.v4AccountLists(accountId: v4AccountId))

            // Sync with settings (handles deleted lists, adds new ones)
            discoverSettings.syncCustomLists(with: response.results)
            discoverSettings.save()

            // Order lists according to settings
            let orderedIds = discoverSettings.customListIds
            customLists = orderedIds.compactMap { id in
                response.results.first { $0.id == id }
            }
        } catch {
            print("Failed to load custom lists: \(error)")
        }

        isLoadingCustomLists = false
    }

    private func loadCacheStats() async {
        cacheSize = await CacheService.shared.getCacheSize()
        cacheStats = await CacheService.shared.getStats()
    }

    private func saveCacheConfig() {
        Task {
            await CacheService.shared.updateConfiguration(cacheConfig)
        }
    }
}

struct TimeIntervalPicker: View {
    let title: String
    @Binding var value: TimeInterval

    private let options: [(label: String, value: TimeInterval)] = [
        ("15 min", 900),
        ("30 min", 1800),
        ("1 hour", 3600),
        ("2 hours", 7200),
        ("6 hours", 21600),
        ("12 hours", 43200),
        ("24 hours", 86400)
    ]

    var body: some View {
        HStack {
            Text(title)
            Spacer()
            Menu {
                ForEach(options, id: \.value) { option in
                    Button {
                        value = option.value
                    } label: {
                        HStack {
                            Text(option.label)
                            if value == option.value {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
            } label: {
                Text(formatTimeInterval(value))
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func formatTimeInterval(_ interval: TimeInterval) -> String {
        if let match = options.first(where: { $0.value == interval }) {
            return match.label
        }
        return "\(Int(interval / 60)) min"
    }
}

struct CustomListRow: View {
    let list: TMDBList
    let isEnabled: Bool
    let onToggle: () -> Void

    var body: some View {
        HStack {
            Button {
                onToggle()
            } label: {
                Image(systemName: isEnabled ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(isEnabled ? .blue : .secondary)
                    .font(.title3)
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 2) {
                Text(list.name)
                    .foregroundStyle(isEnabled ? .primary : .secondary)
                Text("\(list.itemCount) items")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Image(systemName: "line.3.horizontal")
                .foregroundStyle(.secondary)
        }
    }
}

struct DiscoverListRow: View {
    let list: DiscoverListDefinition
    let isEnabled: Bool
    let dateRange: DateRangeType?
    let onToggle: () -> Void
    let onDateRangeChange: (DateRangeType) -> Void

    var body: some View {
        HStack {
            Button {
                onToggle()
            } label: {
                Image(systemName: isEnabled ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(isEnabled ? .blue : .secondary)
                    .font(.title3)
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 2) {
                Text(list.title)
                    .foregroundStyle(isEnabled ? .primary : .secondary)

                if list.isDateConfigurable, let range = dateRange {
                    Text(range.displayName)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            if list.isDateConfigurable {
                Menu {
                    let options = list.dateConfigType == .pastDays
                        ? DateRangeType.pastOptions
                        : DateRangeType.futureOptions
                    ForEach(options, id: \.self) { option in
                        Button {
                            onDateRangeChange(option)
                        } label: {
                            HStack {
                                Text(option.displayName)
                                if option == dateRange {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                } label: {
                    Image(systemName: "calendar")
                        .foregroundStyle(.blue)
                        .font(.body)
                }
                .buttonStyle(.plain)
            }

            Image(systemName: "line.3.horizontal")
                .foregroundStyle(.secondary)
        }
    }
}
