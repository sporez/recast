import SwiftUI

struct DiscoverView: View {
    @StateObject private var viewModel = DiscoverViewModel()
    @StateObject private var authManager = AuthManager.shared
    @State private var showingSettings = false
    @State private var showingAccount = false
    @AppStorage("isCompactMode") private var isCompactMode = false
    
    var body: some View {
        NavigationStack {
            ZStack {
                // Background
                Color(uiColor: .systemBackground)
                    .ignoresSafeArea()
                
                if viewModel.isLoading {
                    ProgressView()
                        .scaleEffect(1.5)
                } else if let error = viewModel.errorMessage {
                    VStack(spacing: 16) {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.largeTitle)
                            .foregroundStyle(.orange)
                        Text("Something went wrong")
                            .font(.headline)
                        Text(error)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                        Button("Retry") {
                            Task { await viewModel.loadData() }
                        }
                        .buttonStyle(.bordered)
                    }
                    .padding()
                } else {
                    ScrollView {
                        VStack(spacing: isCompactMode ? 16 : 24) {
                            ForEach(viewModel.sections) { section in
                                AnyMediaSection(
                                    sectionId: section.id,
                                    title: section.title,
                                    items: section.items,
                                    type: section.type,
                                    endpoint: section.endpoint,
                                    isCompact: isCompactMode,
                                    showRating: section.showRating,
                                    showSubtitle: section.showSubtitle
                                )
                            }
                        }
                        .padding(.vertical)
                    }
                    .refreshable {
                        // Always fetch fresh data on pull-to-refresh
                        await viewModel.loadData(bypassCache: true)
                    }
                }
            }
            .navigationTitle("Discover")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingAccount = true
                    } label: {
                        if authManager.isAuthenticated, let url = authManager.currentUser?.avatarUrl {
                            AsyncImage(url: url) { image in
                                image.resizable()
                            } placeholder: {
                                Image(systemName: "person.crop.circle")
                            }
                            .frame(width: 24, height: 24)
                            .clipShape(Circle())
                        } else if authManager.isAuthenticated {
                            Image(systemName: "person.crop.circle")
                                .foregroundStyle(.primary)
                        } else {
                            Image(systemName: "person.crop.circle.badge.plus")
                                .foregroundStyle(.primary)
                        }
                    }
                }
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showingSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                            .foregroundStyle(.primary)
                    }
                }
            }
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
            .navigationDestination(for: String.self) { tag in
                if tag == "Search" {
                    SearchView()
                }
            }
            // Add Generic Category Destination
            .navigationDestination(for: CategoryDestination.self) { dest in
                CategoryView(title: dest.title, endpoint: dest.endpoint)
            }
            // Add List Destination (for custom lists)
            .navigationDestination(for: ListDestination.self) { dest in
                ListDetailView(listId: dest.listId, title: dest.title)
            }
            // Add Account List Destination (for favorites/watchlist)
            .navigationDestination(for: AccountListDestination.self) { dest in
                AccountListsView(listType: dest == .favorites ? .favorites : .watchlist)
            }
            .sheet(isPresented: $showingSettings) {
                SettingsView()
            }
            .sheet(isPresented: $showingAccount) {
                AccountView()
            }
        }
        .task {
            await viewModel.loadData()
        }
        .onReceive(NotificationCenter.default.publisher(for: .discoverSettingsChanged)) { _ in
            Task {
                await viewModel.loadData()
            }
        }
    }
}

// Helper structs for navigation
struct CategoryDestination: Hashable {
    let title: String
    let endpoint: TMDBEndpoint
}

struct ListDestination: Hashable {
    let listId: Int
    let title: String
}

enum AccountListDestination: String, Hashable {
    case favorites
    case watchlist
}

// Type-erased wrapper for MediaSection that works with [any MediaItem]
struct AnyMediaSection: View {
    let sectionId: String
    let title: String
    let items: [any MediaItem]
    let type: MediaType
    let endpoint: TMDBEndpoint?
    let isCompact: Bool
    let showRating: Bool
    let showSubtitle: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: isCompact ? 6 : 12) {
            // Determine navigation destination based on section type
            if let endpoint = endpoint {
                NavigationLink(value: CategoryDestination(title: title, endpoint: endpoint)) {
                    SectionHeader(title: title, isCompact: isCompact)
                }
                .buttonStyle(PlainButtonStyle())
            } else if sectionId == "my-favorites" {
                NavigationLink(value: AccountListDestination.favorites) {
                    SectionHeader(title: title, isCompact: isCompact)
                }
                .buttonStyle(PlainButtonStyle())
            } else if sectionId == "my-watchlist" {
                NavigationLink(value: AccountListDestination.watchlist) {
                    SectionHeader(title: title, isCompact: isCompact)
                }
                .buttonStyle(PlainButtonStyle())
            } else if sectionId.hasPrefix("custom-"), let listId = Int(sectionId.dropFirst(7)) {
                NavigationLink(value: ListDestination(listId: listId, title: title)) {
                    SectionHeader(title: title, isCompact: isCompact)
                }
                .buttonStyle(PlainButtonStyle())
            } else {
                SectionHeader(title: title, isCompact: isCompact)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: isCompact ? 10 : 16) {
                    ForEach(items, id: \.id) { item in
                        // For mixed sections, get the actual media type from MixedMediaItem
                        let itemType: MediaType = {
                            if let mixedItem = item as? MixedMediaItem {
                                return mixedItem.mediaType
                            }
                            return type
                        }()

                        PosterCard(
                            title: item.titleOrName,
                            subtitle: showSubtitle ? DateUtils.formatMonthDay(item.releaseDateOrFirstAirDate) : nil,
                            posterPath: item.posterPath,
                            voteAverage: item.voteAverage,
                            releaseDate: item.releaseDateOrFirstAirDate,
                            type: itemType,
                            id: item.id,
                            fixedWidth: isCompact ? 85 : 140,
                            showRating: showRating,
                            showMediaType: type == .mixed,  // Show media type badge for mixed sections
                            isCompact: isCompact
                        )
                    }
                }
                .padding(.horizontal)
            }
        }
    }
}

struct MediaSection<T: MediaItem>: View {
    let title: String
    let items: [T]
    let type: MediaType
    let endpoint: TMDBEndpoint?
    let isCompact: Bool
    let showRating: Bool
    let showSubtitle: Bool

    init(title: String, items: [T], type: MediaType, endpoint: TMDBEndpoint? = nil, isCompact: Bool, showRating: Bool = true, showSubtitle: Bool = false) {
        self.title = title
        self.items = items
        self.type = type
        self.endpoint = endpoint
        self.isCompact = isCompact
        self.showRating = showRating
        self.showSubtitle = showSubtitle
    }

    var body: some View {
        VStack(alignment: .leading, spacing: isCompact ? 6 : 12) {
            if let endpoint = endpoint {
                NavigationLink(value: CategoryDestination(title: title, endpoint: endpoint)) {
                    SectionHeader(title: title, isCompact: isCompact)
                }
                .buttonStyle(PlainButtonStyle())
            } else {
                SectionHeader(title: title, isCompact: isCompact)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: isCompact ? 10 : 16) {
                    ForEach(items) { item in
                        PosterCard(
                            title: item.titleOrName,
                            subtitle: showSubtitle ? DateUtils.formatMonthDay(item.releaseDateOrFirstAirDate) : nil,
                            posterPath: item.posterPath,
                            voteAverage: item.voteAverage,
                            releaseDate: item.releaseDateOrFirstAirDate,
                            type: type,
                            id: item.id,
                            fixedWidth: isCompact ? 85 : 140,
                            showRating: showRating,
                            isCompact: isCompact
                        )
                    }
                }
                .padding(.horizontal)
            }
        }
    }
}
