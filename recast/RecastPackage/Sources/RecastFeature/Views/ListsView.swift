import SwiftUI

// Define navigation destinations for ListsView
enum ListsNavigationDestination: Hashable {
    case favorites
    case watchlist
    case customList(id: Int, title: String)
}

struct ListsView: View {
    @State private var viewModel = ListsViewModel()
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
                } else if let error = viewModel.error, viewModel.allLists.isEmpty {
                    ContentUnavailableView {
                        Label("Couldn't Load Lists", systemImage: "exclamationmark.triangle")
                    } description: {
                        Text(error)
                    } actions: {
                        Button("Try Again") {
                            Task { await viewModel.load(forceRefresh: true) }
                        }
                        .buttonStyle(.borderedProminent)
                    }
                } else {
                    ScrollView {
                        VStack(spacing: isCompactMode ? 16 : 24) {
                            if let error = viewModel.error {
                                RefreshErrorBanner(message: error) {
                                    Task { await viewModel.load(forceRefresh: true) }
                                }
                                .padding(.horizontal)
                            }

                            ForEach(viewModel.allLists) { section in
                                Group {
                                    switch section.type {
                                    case .favorites:
                                        SimpleMediaSection(
                                            title: section.type.title,
                                            items: section.items,
                                            isCompact: isCompactMode,
                                            destination: ListsNavigationDestination.favorites
                                        )
                                    case .watchlist:
                                        SimpleMediaSection(
                                            title: section.type.title,
                                            items: section.items,
                                            isCompact: isCompactMode,
                                            destination: ListsNavigationDestination.watchlist
                                        )
                                    case .custom(let list):
                                        SimpleMediaSection(
                                            title: section.type.title,
                                            items: section.items,
                                            isCompact: isCompactMode,
                                            destination: ListsNavigationDestination.customList(id: list.id, title: list.name)
                                        )
                                    }
                                }
                            }

                            if viewModel.isLoading && viewModel.allLists.isEmpty {
                                ProgressView()
                                    .padding(.top, 40)
                            } else if !viewModel.isLoading && viewModel.allLists.isEmpty {
                                ContentUnavailableView("No Items", systemImage: "tray", description: Text("Items you favorite or add to lists will appear here."))
                                    .padding(.top, 40)
                            }
                        }
                        .padding(.vertical)
                    }
                    .refreshable {
                        await viewModel.load(forceRefresh: true)
                    }
                }
            }
            .navigationTitle("Lists")
            .authErrorAlert()
            // Re-runs when the signed-in account changes (the user loads shortly after launch)
            .task(id: authManager.currentUser?.id) {
                await viewModel.load()
            }
            // Handle Media Items (Movies/TV/People)
            .navigationDestination(for: MediaDestination.self) { destination in
                switch destination {
                case .movie(let id):
                    MovieDetailView(id: id)
                case .tv(let id):
                    TVDetailView(id: id)
                case .person(let id):
                    PersonDetailView(id: id)
                }
            }
            // Handle Lists (Favorites/Watchlist/Custom)
            .navigationDestination(for: ListsNavigationDestination.self) { destination in
                switch destination {
                case .favorites:
                    AccountListsView(listType: .favorites)
                case .watchlist:
                    AccountListsView(listType: .watchlist)
                case .customList(let id, let title):
                    ListDetailView(listId: id, title: title)
                }
            }
        }
    }
}

struct SimpleMediaSection<D: Hashable>: View {
    let title: String
    let items: [TMDBListItem]
    let isCompact: Bool
    let destination: D

    var body: some View {
        VStack(alignment: .leading, spacing: isCompact ? 6 : 12) {
            NavigationLink(value: destination) {
                SectionHeader(title: title, isCompact: isCompact)
            }
            .buttonStyle(PlainButtonStyle())

            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: isCompact ? 10 : 16) {
                    ForEach(items, id: \.listKey) { item in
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
