import SwiftUI

struct AccountView: View {
    /// Opened because TMDB rejected the saved key
    let showsRejectedKeyNotice: Bool
    private var authManager = AuthManager.shared
    @State private var customLists: [TMDBList] = []
    @State private var isLoadingLists = false
    @State private var showCreateListSheet = false
    @State private var listToDelete: TMDBList?
    @State private var showDeleteConfirmation = false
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

                    // Custom Lists Section
                    if authManager.hasV4WriteAccess {
                        Section {
                            if isLoadingLists {
                                HStack {
                                    Spacer()
                                    ProgressView()
                                    Spacer()
                                }
                            } else if customLists.isEmpty {
                                Text("No custom lists yet")
                                    .foregroundStyle(.secondary)
                            } else {
                                ForEach(customLists) { list in
                                    NavigationLink {
                                        ListDetailView(listId: list.id, title: list.name)
                                    } label: {
                                        HStack {
                                            Image(systemName: "list.bullet")
                                                .foregroundStyle(.blue)
                                            VStack(alignment: .leading) {
                                                Text(list.name)
                                                Text(MediaFormat.itemCount(list.itemCount))
                                                    .font(.caption)
                                                    .foregroundStyle(.secondary)
                                            }
                                        }
                                    }
                                }
                                .onDelete(perform: deleteList)
                            }

                            Button {
                                showCreateListSheet = true
                            } label: {
                                Label("Create New List", systemImage: "plus.circle")
                            }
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
            .sheet(isPresented: $showCreateListSheet) {
                CreateListSheet { newList in
                    customLists.insert(newList, at: 0)
                }
                .presentationDetents([.medium])
            }
            .alert(
                "Delete \(listToDelete?.name ?? "list")?",
                isPresented: $showDeleteConfirmation
            ) {
                Button("Delete", role: .destructive) {
                    if let list = listToDelete {
                        Task { await performDelete(list) }
                    }
                }
                Button("Cancel", role: .cancel) {
                    listToDelete = nil
                }
            } message: {
                Text("This will permanently delete this list and cannot be undone.")
            }
            .task {
                await loadCustomLists()
            }
            .refreshable {
                await loadCustomLists()
            }
            .onChange(of: authManager.hasV4WriteAccess) { _, hasAccess in
                if hasAccess {
                    Task {
                        await loadCustomLists()
                    }
                }
            }
        }
    }

    private func loadCustomLists() async {
        // v4 API needs the v4 account ID, not the v3 user ID
        guard let v4AccountId = authManager.v4AccountId else {
            return
        }

        isLoadingLists = true

        do {
            let response: TMDBListResponse = try await TMDBService.shared.fetch(.v4AccountLists(accountId: v4AccountId))
            customLists = response.results
        } catch TMDBError.v4TokenExpired {
            authManager.errorMessage = "Your list access has expired. Please re-authorize below."
        } catch {
            authManager.errorMessage = "Failed to load lists: \(error.localizedDescription)"
        }

        isLoadingLists = false
    }

    private func deleteList(at offsets: IndexSet) {
        guard let index = offsets.first else { return }
        listToDelete = customLists[index]
        showDeleteConfirmation = true
    }

    private func performDelete(_ list: TMDBList) async {
        do {
            let _: StatusResponse = try await TMDBService.shared.delete(endpoint: .v4DeleteList(listId: list.id))
            await TMDBService.shared.invalidateUserCache()
            customLists.removeAll { $0.id == list.id }
        } catch {
            Log.data.error("Failed to delete list: \(error.localizedDescription)")
            authManager.errorMessage = "Couldn't delete \(list.name). \(error.localizedDescription)"
        }
        listToDelete = nil
    }
}

// MARK: - Create List Sheet

// MARK: - Account Lists View (for Favorites/Watchlist)

enum AccountListType {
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
    @State private var selectedMediaType: MediaType = .movie
    private var authManager = AuthManager.shared

    var body: some View {
        VStack {
            Picker("Media Type", selection: $selectedMediaType) {
                Text("Movies").tag(MediaType.movie)
                Text("TV Shows").tag(MediaType.tv)
            }
            .pickerStyle(.segmented)
            .padding()

            if let sessionId = authManager.sessionId, let accountId = authManager.currentUser?.id {
                let endpoint = getEndpoint(accountId: accountId, sessionId: sessionId)
                CategoryView(title: listType.title, endpoint: endpoint)
                    .id(endpoint)
            } else {
                ContentUnavailableView("Please log in", systemImage: "person.slash")
            }
        }
        .navigationTitle(listType.title)
        .navigationBarTitleDisplayMode(.inline)
    }

    func getEndpoint(accountId: Int, sessionId: String) -> TMDBEndpoint {
        switch (listType, selectedMediaType) {
        case (.favorites, .movie):
            return .accountFavoriteMovies(accountId: accountId, sessionId: sessionId)
        case (.favorites, .tv):
            return .accountFavoriteTV(accountId: accountId, sessionId: sessionId)
        case (.watchlist, .movie):
            return .accountWatchlistMovies(accountId: accountId, sessionId: sessionId)
        case (.watchlist, .tv):
            return .accountWatchlistTV(accountId: accountId, sessionId: sessionId)
        default:
            return .popularMovies
        }
    }
}

// MARK: - Create List Sheet

struct CreateListSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var listName = ""
    @State private var listDescription = ""
    @State private var isPublic = false
    @State private var isCreating = false
    @State private var errorMessage: String?

    let onCreated: (TMDBList) -> Void

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("List Name", text: $listName)
                    TextField("Description (optional)", text: $listDescription, axis: .vertical)
                        .lineLimit(3...6)
                }

                Section {
                    Toggle("Public List", isOn: $isPublic)
                } footer: {
                    Text("Public lists can be viewed by anyone on TMDB.")
                }

                if let error = errorMessage {
                    Section {
                        Text(error)
                            .foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle("New List")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        Task { await createList() }
                    }
                    .disabled(listName.trimmingCharacters(in: .whitespaces).isEmpty || isCreating)
                }
            }
            .interactiveDismissDisabled(isCreating)
        }
    }

    private func createList() async {
        isCreating = true
        errorMessage = nil

        do {
            let request = CreateListRequest(
                name: listName.trimmingCharacters(in: .whitespaces),
                description: listDescription.trimmingCharacters(in: .whitespaces),
                isPublic: isPublic
            )

            let response: CreateListResponse = try await TMDBService.shared.post(
                endpoint: .v4CreateList,
                body: request
            )

            if response.success, let listId = response.id {
                let newList = TMDBList(
                    id: listId,
                    name: listName,
                    description: listDescription,
                    posterPath: nil,
                    backdropPath: nil,
                    itemCount: 0,
                    averageRating: nil,
                    runtime: nil,
                    isPublic: isPublic
                )
                await TMDBService.shared.invalidateUserCache()
                onCreated(newList)
                dismiss()
            } else {
                errorMessage = response.statusMessage
            }
        } catch {
            errorMessage = "Failed to create list: \(error.localizedDescription)"
        }

        isCreating = false
    }
}
