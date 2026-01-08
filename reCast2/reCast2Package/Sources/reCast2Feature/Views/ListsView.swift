import SwiftUI

struct ListsView: View {
    @StateObject private var viewModel = ListsViewModel()
    @ObservedObject private var authManager = AuthManager.shared
    @AppStorage("isCompactMode") private var isCompactMode = false

    var body: some View {
        NavigationStack {
            ZStack {
                Color(uiColor: .systemBackground)
                    .ignoresSafeArea()

                if !authManager.isAuthenticated {
                    ContentUnavailableView {
                        Label("Log in to see your lists", systemImage: "person.crop.circle.badge.plus")
                    } description: {
                        Text("Manage your favorites, watchlist and custom TMDB lists.")
                    } actions: {
                        Button("Log In") {
                            authManager.login()
                        }
                        .buttonStyle(.borderedProminent)
                    }
                } else if let error = viewModel.error {
                    VStack(spacing: 16) {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.largeTitle)
                            .foregroundStyle(.orange)
                        Text("Failed to load lists")
                            .font(.headline)
                        Text(error)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                        Button("Retry") {
                            Task { await viewModel.load() }
                        }
                        .buttonStyle(.bordered)
                    }
                    .padding()
                } else {
                    ScrollView {
                        VStack(spacing: isCompactMode ? 16 : 24) {
                            // Favorites Carousel
                            if !viewModel.favorites.isEmpty {
                                SimpleMediaSection(title: "Favorites", items: viewModel.favorites, isCompact: isCompactMode, destination: AccountListsView(listType: .favorites))
                            }

                            // Watchlist Carousel
                            if !viewModel.watchlist.isEmpty {
                                SimpleMediaSection(title: "Watch Later", items: viewModel.watchlist, isCompact: isCompactMode, destination: AccountListsView(listType: .watchlist))
                            }

                            // Custom Lists Carousels
                            ForEach(viewModel.customLists, id: \.list.id) { pair in
                                if !pair.items.isEmpty {
                                    SimpleMediaSection(title: pair.list.name, items: pair.items, isCompact: isCompactMode, destination: ListDetailView(listId: pair.list.id, title: pair.list.name))
                                }
                            }

                            if viewModel.isLoading && viewModel.favorites.isEmpty && viewModel.watchlist.isEmpty {
                                ProgressView()
                                    .padding(.top, 40)
                            } else if !viewModel.isLoading && viewModel.favorites.isEmpty && viewModel.watchlist.isEmpty && viewModel.customLists.isEmpty {
                                ContentUnavailableView("No Items", systemImage: "tray", description: Text("Items you favorite or add to lists will appear here."))
                                    .padding(.top, 40)
                            }
                        }
                        .padding(.vertical)
                    }
                    .refreshable {
                        await viewModel.load()
                    }
                }
            }
            .navigationTitle("Lists")
            .task {
                if authManager.isAuthenticated {
                    await viewModel.load()
                }
            }
        }
    }
}

struct SimpleMediaSection: View {
    let title: String
    let items: [TMDBListItem]
    let isCompact: Bool
    let destination: AnyView

    init<V: View>(title: String, items: [TMDBListItem], isCompact: Bool, destination: V) {
        self.title = title
        self.items = items
        self.isCompact = isCompact
        self.destination = AnyView(destination)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: isCompact ? 6 : 12) {
            NavigationLink(destination: destination) {
                SectionHeader(title: title, isCompact: isCompact)
            }
            .buttonStyle(PlainButtonStyle())

            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: isCompact ? 10 : 16) {
                    ForEach(items) { item in
                        let isMovie = item.mediaTypeOrDefault == "movie"
                        PosterCard(
                            title: item.titleOrName,
                            subtitle: isMovie ? DateUtils.formatMonthDay(item.releaseDate) : nil,
                            posterPath: item.posterPath,
                            voteAverage: item.voteAverage ?? 0,
                            type: isMovie ? .movie : .tv,
                            id: item.id,
                            fixedWidth: isCompact ? 85 : 140,
                            showRating: false,
                            showMediaType: true,
                            isCompact: isCompact
                        )
                    }
                }
                .padding(.horizontal)
            }
        }
    }
}
