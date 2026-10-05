import SwiftUI

struct MovieDetailView: View {
    let id: Int
    @State private var viewModel: MovieDetailViewModel
    @State private var safariURL: URL?
    @State private var spoilerSettings = SpoilerSettings()
    @State private var showSpoilerSettings = false
    @State private var showWatchProviders = false
    @State private var showRatingSheet = false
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
                        
                        // Overview
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Overview")
                                .font(.headline)
                            Text(movie.overview)
                                .font(.body)
                                .foregroundStyle(.secondary)
                                .lineSpacing(4)
                                .redacted(reason: spoilerSettings.hideSummaries ? .placeholder : [])
                                .accessibilityLabel(spoilerSettings.hideSummaries ? "Overview hidden to avoid spoilers" : movie.overview)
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
                    .accessibilityLabel("More")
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
            RatingSheet(title: viewModel.movie?.title ?? "Movie", currentRating: viewModel.account.userRating) { rating in
                Task { await viewModel.account.rate(value: rating) }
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
