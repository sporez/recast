import SwiftUI

struct DiscoverView: View {
    @State private var viewModel = DiscoverViewModel()
    private var authManager = AuthManager.shared
    private var settings = SettingsStore.shared
    @State private var showingSettings = false
    @State private var showingAccount = false
    /// The Account sheet opens by itself only once per launch when the key is rejected
    @State private var didPromptForKey = false
    @AppStorage("isCompactMode") private var isCompactMode = false
    
    var body: some View {
        NavigationStack {
            ZStack {
                // Background
                Color(uiColor: .systemBackground)
                    .ignoresSafeArea()
                
                if viewModel.sections.isEmpty {
                    if viewModel.isLoading {
                        ProgressView()
                            .scaleEffect(1.5)
                    } else if let error = viewModel.errorMessage {
                        ContentUnavailableView {
                            Label("Something Went Wrong", systemImage: "exclamationmark.triangle")
                        } description: {
                            Text(error)
                        } actions: {
                            if viewModel.credentialProblem {
                                Button("Check API Key") {
                                    showingAccount = true
                                }
                                .buttonStyle(.borderedProminent)
                                Button("Try Again") {
                                    Task { await viewModel.loadData(bypassCache: true) }
                                }
                                .buttonStyle(.bordered)
                            } else {
                                Button("Try Again") {
                                    Task { await viewModel.loadData(bypassCache: true) }
                                }
                                .buttonStyle(.borderedProminent)
                            }
                        }
                    } else {
                        ContentUnavailableView {
                            Label("No Lists Enabled", systemImage: "rectangle.stack")
                        } description: {
                            Text("Choose which lists appear on Discover in Settings.")
                        } actions: {
                            Button("Open Settings") {
                                showingSettings = true
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                } else {
                    ScrollView {
                        VStack(spacing: isCompactMode ? 16 : 24) {
                            if let error = viewModel.errorMessage {
                                RefreshErrorBanner(message: error) {
                                    Task { await viewModel.loadData(bypassCache: true) }
                                }
                                .padding(.horizontal)
                            }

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
                        if authManager.isAuthenticated {
                            Image(systemName: "person.crop.circle.fill")
                                .foregroundStyle(.primary)
                        } else {
                            Image(systemName: "person.crop.circle.badge.plus")
                                .foregroundStyle(.primary)
                        }
                    }
                    .accessibilityLabel(authManager.isAuthenticated ? "Account" : "Sign In")
                }
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showingSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                            .foregroundStyle(.primary)
                    }
                    .accessibilityLabel("Settings")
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
                AccountView(showsRejectedKeyNotice: viewModel.credentialProblem)
            }
        }
        .task {
            // Auto-prompt for setup if keys are missing
            if TMDBConfig.apiKey.isEmpty {
                showingAccount = true
            }
            await viewModel.loadData()
        }
        .onChange(of: showingAccount) { _, isPresented in
            if !isPresented {
                Task {
                    await viewModel.loadData(bypassCache: true)
                }
            }
        }
        .onChange(of: viewModel.credentialProblem) { _, isRejected in
            if isRejected && !didPromptForKey {
                didPromptForKey = true
                showingAccount = true
            }
        }
        .onChange(of: settings.discover) {
            viewModel.settingsDidChange()
        }
    }
}

/// Inline notice shown above existing content when a refresh fails.
struct RefreshErrorBanner: View {
    let message: String
    let retry: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.orange)
                .accessibilityHidden(true)
            Text(message)
                .font(.subheadline)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button("Retry", action: retry)
                .font(.subheadline.bold())
        }
        .padding(12)
        .background(.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
        .accessibilityElement(children: .combine)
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
                SectionHeader(title: title, isCompact: isCompact, showsChevron: false)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: isCompact ? 10 : 16) {
                    // Movies and TV shows can share a numeric id, so key by type and id
                    ForEach(items.map { item in (key: "\((item as? MixedMediaItem)?.mediaType ?? type)-\(item.id)", item: item) }, id: \.key) { entry in
                        let item = entry.item
                        // For mixed sections, get the actual media type from MixedMediaItem
                        let itemType: MediaType = (item as? MixedMediaItem)?.mediaType ?? type

                        PosterCard(
                            title: item.titleOrName,
                            subtitle: showSubtitle ? DateUtils.cardDate(item.releaseDateOrFirstAirDate) : nil,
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
                SectionHeader(title: title, isCompact: isCompact, showsChevron: false)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: isCompact ? 10 : 16) {
                    ForEach(items) { item in
                        PosterCard(
                            title: item.titleOrName,
                            subtitle: showSubtitle ? DateUtils.cardDate(item.releaseDateOrFirstAirDate) : nil,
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
