import SwiftUI

struct MovieDetailView: View {
    let id: Int
    @StateObject private var viewModel: MovieDetailViewModel
    @ObservedObject private var favoritesManager = FavoritesManager.shared
    @State private var safariURL: URL?
    @State private var spoilerSettings = SpoilerSettings()
    @State private var showSpoilerSettings = false
    @State private var showWatchProviders = false
    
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
            if let movie = viewModel.movie {
                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 8) {
                        let isFav = favoritesManager.isFavorite(id: movie.id, type: .movie)
                        Button {
                            let item = FavoriteItem(id: movie.id, type: .movie, title: movie.title, posterPath: movie.posterPath, voteAverage: movie.voteAverage, releaseDate: movie.releaseDate)
                            favoritesManager.toggle(item)
                        } label: {
                            Image(systemName: isFav ? "pin.fill" : "pin")
                        }
                        
                        Menu {
                            Button {
                                let item = FavoriteItem(id: movie.id, type: .movie, title: movie.title, posterPath: movie.posterPath, voteAverage: movie.voteAverage, releaseDate: movie.releaseDate)
                                favoritesManager.toggle(item)
                            } label: {
                                Label(isFav ? "Remove from Favorites" : "Add to Favorites", systemImage: isFav ? "heart.slash" : "heart")
                            }
                            
                            ShareLink(item: URL(string: "https://www.themoviedb.org/movie/\(movie.id)")!) {
                                Label("Share", systemImage: "square.and.arrow.up")
                            }
                            
                            Divider()
                            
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
                        } label: {
                            Image(systemName: "ellipsis.circle")
                        }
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
        .task {
            spoilerSettings = SpoilerSettings.load()
            await viewModel.load()
        }
        .onChange(of: spoilerSettings) { _, newValue in
            newValue.save()
        }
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
    @ObservedObject private var favoritesManager = FavoritesManager.shared
    @State private var safariURL: URL?
    @State private var spoilerSettings = SpoilerSettings()
    @State private var showSpoilerSettings = false
    @State private var showWatchProviders = false
    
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
            if let show = viewModel.show {
                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 8) {
                        let isFav = favoritesManager.isFavorite(id: show.id, type: .tv)
                        Button {
                            let item = FavoriteItem(id: show.id, type: .tv, title: show.name, posterPath: show.posterPath, voteAverage: show.voteAverage, releaseDate: show.firstAirDate)
                            favoritesManager.toggle(item)
                        } label: {
                            Image(systemName: isFav ? "pin.fill" : "pin")
                        }
                        
                        Menu {
                            Button {
                                let item = FavoriteItem(id: show.id, type: .tv, title: show.name, posterPath: show.posterPath, voteAverage: show.voteAverage, releaseDate: show.firstAirDate)
                                favoritesManager.toggle(item)
                            } label: {
                                Label(isFav ? "Remove from Favorites" : "Add to Favorites", systemImage: isFav ? "heart.slash" : "heart")
                            }
                            
                            ShareLink(item: URL(string: "https://www.themoviedb.org/tv/\(show.id)")!) {
                                Label("Share", systemImage: "square.and.arrow.up")
                            }
                            
                            Divider()
                            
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
                        } label: {
                            Image(systemName: "ellipsis.circle")
                        }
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
        .task {
            spoilerSettings = SpoilerSettings.load()
            await viewModel.load()
        }
        .onChange(of: spoilerSettings) { _, newValue in
            newValue.save()
        }
    }
}



struct SettingsView: View {
    @State private var apiKey: String = TMDBConfig.apiKey
    @AppStorage("isCompactMode") private var isCompactMode = false
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Compact Home View", isOn: $isCompactMode)
                } header: {
                    Text("Appearance")
                }
                
                Section {
                    SecureField("TMDB API Key", text: $apiKey)
                } header: {
                    Text("API Configuration")
                } footer: {
                    Text("Enter your TMDB API v3 key here. You can get one from thetmdb.org.")
                }
            }
            .navigationTitle("Settings")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        TMDBConfig.apiKey = apiKey
                        dismiss()
                    }
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
    }
}
