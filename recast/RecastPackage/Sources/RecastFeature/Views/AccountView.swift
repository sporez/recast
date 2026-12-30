import SwiftUI

struct AccountView: View {
    /// Opened because TMDB rejected the saved key
    let showsRejectedKeyNotice: Bool
    private var authManager = AuthManager.shared
    @State private var apiKey: String = TMDBConfig.apiKey
    @State private var v4Token: String = TMDBConfig.v4AccessToken
    @State private var credentialCheck = CredentialCheckModel()
    @State private var safariURL: URL?
    @Environment(\.dismiss) private var dismiss

    private var hasCredentials: Bool {
        TMDBConfig.hasCredentials(apiKey: apiKey, readToken: v4Token)
    }

    init(showsRejectedKeyNotice: Bool = false) {
        self.showsRejectedKeyNotice = showsRejectedKeyNotice
    }

    var body: some View {
        NavigationStack {
            List {
                // Driven by the live check, not the Discover load that opened the sheet:
                // that error is stale once a new key is pasted (and was "missing", not "rejected", on first run)
                if showsRejectedKeyNotice && credentialCheck.hasRejectedCredential {
                    Section {
                        // Coloured icon, primary text: orange text is hard to read in light mode
                        Label {
                            Text("TMDB didn't accept your saved key. Check it under API Configuration below.")
                        } icon: {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(.orange)
                        }
                    }
                }

                if !hasCredentials {
                    // First-run setup
                    Section {
                        VStack(spacing: 16) {
                            Image(systemName: "key.fill")
                                .font(.system(size: 52))
                                .foregroundStyle(.secondary)
                                .padding(.top, 12)
                                .accessibilityHidden(true)

                            Text("Connect to TMDB")
                                .font(.title2)
                                .fontWeight(.bold)

                            Text("Recast shows movie and TV information from TMDB, the free community database. Paste your TMDB API key or API read access token below. Both are free with a TMDB account.")
                                .multilineTextAlignment(.center)
                                .foregroundStyle(.secondary)

                            Button {
                                safariURL = TMDBConfig.apiSettingsURL
                            } label: {
                                Label("Get a Free API Key", systemImage: "arrow.up.right.square")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.glassProminent)
                            .controlSize(.large)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.bottom, 12)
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
                            .foregroundStyle(.primary)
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
                                .foregroundStyle(.secondary)
                                .accessibilityHidden(true)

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
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.glassProminent)
                            .controlSize(.large)
                        }
                        .padding()
                    }
                    .listRowBackground(Color.clear)
                }

                // API Configuration Section (always visible)
                Section {
                    SecureField("API key", text: $apiKey)
                        .onChange(of: apiKey) { _, newValue in
                            TMDBConfig.apiKey = newValue
                        }
                    CredentialStatusRow(status: credentialCheck.apiKeyStatus, name: "API key")
                    SecureField("API read access token", text: $v4Token)
                        .onChange(of: v4Token) { _, newValue in
                            TMDBConfig.v4AccessToken = newValue
                        }
                    CredentialStatusRow(status: credentialCheck.tokenStatus, name: "read access token")
                } header: {
                    Text("API Configuration")
                } footer: {
                    Text("Either one lets you browse. The read access token is also needed to create and edit lists. Both are on TMDB's API settings page.")
                }
            }
            .navigationTitle("Account")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .disabled(!hasCredentials)
                }
            }
            .interactiveDismissDisabled(!hasCredentials)
            .task(id: "\(apiKey)|\(v4Token)") {
                await credentialCheck.check(apiKey: apiKey, token: v4Token)
            }
            .safariSheet(url: $safariURL)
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

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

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
                    LazyVGrid(columns: PosterGrid.columns(for: horizontalSizeClass), spacing: 20) {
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

/// "✓ API key works" / "✗ TMDB didn't accept this API key" under a credential field.
private struct CredentialStatusRow: View {
    let status: CredentialCheckModel.Status
    /// As it reads mid-sentence: "API key", "read access token"
    let name: String

    private var capitalizedName: String {
        name.prefix(1).uppercased() + name.dropFirst()
    }

    var body: some View {
        switch status {
        case .empty:
            EmptyView()
        case .checking:
            HStack(spacing: 8) {
                ProgressView()
                Text("Checking with TMDB…")
            }
            .font(.footnote)
            .foregroundStyle(.secondary)
        case .valid:
            Label {
                Text("\(capitalizedName) works")
                    .foregroundStyle(.secondary)
            } icon: {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            }
            .font(.footnote)
        case .rejected:
            Label {
                Text("TMDB didn't accept this \(name)")
            } icon: {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(.red)
            }
            .font(.footnote)
        case .unchecked:
            Label("Couldn't reach TMDB to check it", systemImage: "wifi.slash")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }
}
