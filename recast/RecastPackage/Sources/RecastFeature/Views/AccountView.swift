import SwiftUI

struct AccountView: View {
    /// Opened because TMDB rejected the saved key
    let showsRejectedKeyNotice: Bool
    private var authManager = AuthManager.shared
    @State private var apiKey: String = TMDBConfig.apiKey
    @State private var v4Token: String = TMDBConfig.v4AccessToken
    @Environment(\.dismiss) private var dismiss

    init(showsRejectedKeyNotice: Bool = false) {
        self.showsRejectedKeyNotice = showsRejectedKeyNotice
    }

    var body: some View {
        NavigationStack {
            List {
                if showsRejectedKeyNotice && !apiKey.isEmpty {
                    Section {
                        Label("TMDB didn't accept this API key. Check it under API Configuration below.",
                              systemImage: "exclamationmark.triangle.fill")
                            .foregroundStyle(.orange)
                    }
                }

                if apiKey.isEmpty {
                    // Onboarding / Setup Section
                    Section {
                        VStack(spacing: 20) {
                            Image(systemName: "key.fill")
                                .font(.system(size: 60))
                                .foregroundStyle(.blue)
                                .padding(.top, 20)

                            Text("Setup Required")
                                .font(.title2)
                                .fontWeight(.bold)

                            Text("To start using the app, please enter your TMDB API Key (v3) below. You can find this in your Account Settings on the TMDB website.\n\nv4 Access Token is required for custom user lists.")
                                .multilineTextAlignment(.center)
                                .foregroundStyle(.secondary)
                                .padding(.horizontal)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.bottom, 20)
                    }
                    .listRowBackground(Color.clear)
                } else if authManager.isAuthenticated {
                    // User Profile Section
                    Section {
                        VStack(spacing: 12) {
                            // Avatar
                            CachedAsyncImage(url: authManager.currentUser?.avatarUrl) { image in
                                image
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 100, height: 100)
                                    .clipShape(Circle())
                            } placeholder: {
                                Image(systemName: "person.crop.circle.fill")
                                    .resizable()
                                    .scaledToFit()
                                    .foregroundStyle(.gray)
                                    .frame(width: 100, height: 100)
                            }

                            // Name and username
                            VStack(spacing: 4) {
                                if let name = authManager.currentUser?.name, !name.isEmpty, name != authManager.currentUser?.username {
                                    Text(name)
                                        .font(.largeTitle)
                                        .fontWeight(.bold)
                                    Text("@\(authManager.currentUser?.username ?? "")")
                                        .font(.body)
                                        .foregroundStyle(.secondary)
                                } else {
                                    Text("@\(authManager.currentUser?.username ?? "")")
                                        .font(.largeTitle)
                                        .fontWeight(.bold)
                                }
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.top, 20)
                        .padding(.bottom, 8)
                    }
                    .listRowBackground(Color.clear)

                    // Creating, renaming and deleting lists lives in the Lists tab
                    if authManager.hasV4WriteAccess {
                        Section {
                            Label("Manage your lists from the Lists tab.", systemImage: "list.bullet")
                                .foregroundStyle(.secondary)
                        } header: {
                            Text("My Lists")
                        }
                    }

                    // Authorization Section (only show if not authorized but v4 token is present)
                    if !authManager.hasV4WriteAccess && !v4Token.isEmpty {
                        Section {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Enable Custom Lists")
                                    .font(.headline)
                                Text("Authorize to create, edit, and add movies/TV shows to your custom TMDB lists.")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.vertical, 4)

                            Button {
                                authManager.authorizeV4WriteAccess()
                            } label: {
                                Label("Authorize List Access", systemImage: "list.badge.ellipsis")
                            }
                        } header: {
                            Text("List Management")
                        } footer: {
                            Text("You'll be redirected to TMDB to grant permission.")
                        }
                    }

                    // Log Out Section
                    Section {
                        Button(role: .destructive) {
                            authManager.logout()
                        } label: {
                            Text("Log Out")
                        }
                    }
                } else {
                    // Not Logged In
                    Section {
                        VStack(spacing: 20) {
                            Image(systemName: "person.crop.circle.badge.plus")
                                .font(.system(size: 60))
                                .foregroundStyle(.blue)

                            Text("Log in to TMDB")
                                .font(.title2)
                                .fontWeight(.bold)

                            Text("Create and manage custom lists of movies and TV shows.")
                                .multilineTextAlignment(.center)
                                .foregroundStyle(.secondary)

                            Button {
                                authManager.login()
                            } label: {
                                Text("Log In with TMDB")
                                    .font(.headline)
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(Color.blue)
                                    .foregroundColor(.white)
                                    .cornerRadius(10)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding()
                    }
                    .listRowBackground(Color.clear)
                }

                // API Configuration Section (always visible)
                Section {
                    SecureField("TMDB API Key (v3)", text: $apiKey)
                        .onChange(of: apiKey) { _, newValue in
                            TMDBConfig.apiKey = newValue
                        }
                    SecureField("TMDB Access Token (v4)", text: $v4Token)
                        .onChange(of: v4Token) { _, newValue in
                            TMDBConfig.v4AccessToken = newValue
                        }
                } header: {
                    Text("API Configuration")
                } footer: {
                    Text("The Access Token (v4) is required for mixed-media custom lists. You can find it in your TMDB account settings.")
                }
            }
            .navigationTitle("Account")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .disabled(apiKey.isEmpty)
                }
            }
            .interactiveDismissDisabled(apiKey.isEmpty)
            .authErrorAlert()
            .mediaDestinations()
        }
    }
}

// MARK: - Account Lists View (for Favorites/Watchlist)

enum AccountListType: Sendable {
    case favorites
    case watchlist

    var title: String {
        switch self {
        case .favorites: return "Favorites"
        case .watchlist: return "Watchlist"
        }
    }
}

struct AccountListsView: View {
    let listType: AccountListType
    @State private var filter: ListFilter = .all
    @State private var sort: ListSortOrder = .newestAdded
    @State private var results: PagedResults<TMDBListItem>?
    @State private var removeError: String?
    private var authManager = AuthManager.shared

    private let columns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]

    init(listType: AccountListType) {
        self.listType = listType
    }

    var body: some View {
        ScrollView {
            Picker("Show", selection: $filter) {
                ForEach(ListFilter.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)

            if let results {
                if results.items.isEmpty {
                    PagedResultsPlaceholder(results: results) {
                        ContentUnavailableView("Nothing Here Yet", systemImage: listType == .watchlist ? "bookmark" : "heart",
                                               description: Text(listType == .watchlist
                                                                 ? "Tap the bookmark on any title page to save it here."
                                                                 : "Add titles to Favorites from the bookmark menu on any title page."))
                    }
                } else {
                    LazyVGrid(columns: columns, spacing: 20) {
                        ForEach(results.items, id: \.listKey) { item in
                            let isMovie = item.mediaTypeOrDefault == "movie"
                            PosterCard(
                                title: item.titleOrName,
                                subtitle: DateUtils.cardDate(isMovie ? item.releaseDate : item.firstAirDate),
                                posterPath: item.posterPath,
                                voteAverage: item.voteAverage ?? 0,
                                type: isMovie ? .movie : .tv,
                                id: item.id,
                                showRating: true,
                                showMediaType: filter == .all,
                                removeTitle: "Remove from \(listType.title)",
                                onRemove: { remove(item, from: results) }
                            )
                        }
                    }
                    .padding()

                    PaginationFooter(results: results)
                }
            } else if !authManager.isAuthenticated {
                ContentUnavailableView("Please log in", systemImage: "person.slash")
            }
        }
        .navigationTitle(listType.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Picker("Sort By", selection: $sort) {
                        ForEach(ListSortOrder.accountListOptions) { Text($0.title).tag($0) }
                    }
                } label: {
                    Image(systemName: "arrow.up.arrow.down")
                }
                .accessibilityLabel("Sort")
            }
        }
        .refreshable {
            await results?.refresh()
        }
        .task(id: "\(filter.rawValue)-\(sort.rawValue)") {
            guard let sessionId = authManager.sessionId, let accountId = authManager.currentUser?.id else { return }
            let feed = AccountListFeed.results(listType: listType, filter: filter, oldestFirst: sort == .oldestAdded,
                                               accountId: accountId, sessionId: sessionId)
            results = feed
            await feed.loadFirstPageIfNeeded()
        }
        .alert("Couldn't Remove", isPresented: Binding(get: { removeError != nil }, set: { if !$0 { removeError = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(removeError ?? "")
        }
    }

    private func remove(_ item: TMDBListItem, from results: PagedResults<TMDBListItem>) {
        guard let session = AccountSession.current else { return }
        Task {
            do {
                try await ListEditing.remove(item, from: listType == .watchlist ? .watchlist : .favorites,
                                             session: session, client: TMDBService.shared)
                withAnimation { results.remove { $0.listKey == item.listKey } }
            } catch {
                removeError = "Couldn't remove \(item.titleOrName) from \(listType.title). \(error.localizedDescription)"
            }
        }
    }
}
