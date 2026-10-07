import SwiftUI

// Define navigation destinations for ListsView
enum ListsNavigationDestination: Hashable {
    case favorites
    case watchlist
    case customList(id: Int, title: String)
}

struct ListsView: View {
    @State private var viewModel = ListsViewModel()
    private var authManager = AuthManager.shared
    @State private var showCreateList = false
    @State private var showListAccessInfo = false
    @State private var showAccount = false
    @State private var listToRename: TMDBList?
    @State private var renameText = ""
    @State private var listToDelete: TMDBList?

    var body: some View {
        NavigationStack {
            Group {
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
                } else if viewModel.allLists.isEmpty {
                    if viewModel.isLoading {
                        ProgressView()
                    } else {
                        ContentUnavailableView("No Lists", systemImage: "tray",
                                               description: Text("Titles you save to your watchlist, favorites or lists appear here."))
                    }
                } else {
                    lists
                }
            }
            .navigationTitle("Lists")
            .toolbar {
                if authManager.isAuthenticated {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            requireListAccess { showCreateList = true }
                        } label: {
                            Image(systemName: "plus")
                        }
                        .accessibilityLabel("New List")
                    }
                }
            }
            .sheet(isPresented: $showCreateList) {
                CreateListSheet { _ in
                    Task { await viewModel.load(forceRefresh: true) }
                }
            }
            .sheet(isPresented: $showAccount) {
                AccountView()
            }
            .alert("Rename List", isPresented: Binding(
                get: { listToRename != nil },
                set: { if !$0 { listToRename = nil } }
            )) {
                TextField("Name", text: $renameText)
                Button("Save") {
                    if let list = listToRename {
                        Task { await viewModel.rename(list, to: renameText) }
                    }
                }
                Button("Cancel", role: .cancel) {}
            }
            .confirmationDialog(
                "Delete \(listToDelete?.name ?? "this list")?",
                isPresented: Binding(
                    get: { listToDelete != nil },
                    set: { if !$0 { listToDelete = nil } }
                ),
                titleVisibility: .visible
            ) {
                Button("Delete List", role: .destructive) {
                    if let list = listToDelete {
                        Task { await viewModel.delete(list) }
                    }
                }
            } message: {
                Text("This permanently deletes the list on TMDB.")
            }
            .alert("Couldn't Update List", isPresented: Binding(
                get: { viewModel.actionError != nil },
                set: { if !$0 { viewModel.actionError = nil } }
            )) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(viewModel.actionError ?? "")
            }
            .alert("Lists Need Access", isPresented: $showListAccessInfo) {
                if TMDBConfig.v4AccessToken.isEmpty {
                    Button("Open Account") { showAccount = true }
                } else {
                    Button("Authorize") { authManager.authorizeV4WriteAccess() }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                if TMDBConfig.v4AccessToken.isEmpty {
                    Text("Creating and editing lists needs your TMDB access token (v4). Add it under API Configuration in Account.")
                } else {
                    Text("Allow Recast to create and edit your TMDB lists. You'll approve it on TMDB.")
                }
            }
            .authErrorAlert()
            // Re-runs when the signed-in account changes (the user loads shortly after launch)
            .task(id: authManager.currentUser?.id) {
                await viewModel.load()
            }
            .mediaDestinations()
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

    private var lists: some View {
        let pinned = viewModel.allLists.filter { !$0.type.isCustom }
        let custom = viewModel.allLists.filter { $0.type.isCustom }
        return List {
            if let error = viewModel.error {
                Section {
                    RefreshErrorBanner(message: error) {
                        Task { await viewModel.load(forceRefresh: true) }
                    }
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            }

            Section {
                ForEach(pinned) { section in
                    ListRow(section: section)
                }
            }

            if !custom.isEmpty {
                Section("My Lists") {
                    ForEach(custom) { section in
                        if case .custom(let list) = section.type {
                            ListRow(section: section)
                                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                    Button(role: .destructive) {
                                        requireListAccess { listToDelete = list }
                                    } label: {
                                        Label("Delete", systemImage: "trash")
                                    }
                                    Button {
                                        requireListAccess { startRenaming(list) }
                                    } label: {
                                        Label("Rename", systemImage: "pencil")
                                    }
                                }
                                .contextMenu {
                                    Button {
                                        requireListAccess { startRenaming(list) }
                                    } label: {
                                        Label("Rename", systemImage: "pencil")
                                    }
                                    Button(role: .destructive) {
                                        requireListAccess { listToDelete = list }
                                    } label: {
                                        Label("Delete", systemImage: "trash")
                                    }
                                }
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .refreshable {
            await viewModel.load(forceRefresh: true)
        }
    }

    private func startRenaming(_ list: TMDBList) {
        renameText = list.name
        listToRename = list
    }

    /// Creating, renaming and deleting lists use TMDB's v4 API, which needs list access.
    private func requireListAccess(_ action: () -> Void) {
        if authManager.hasV4WriteAccess {
            action()
        } else {
            showListAccessInfo = true
        }
    }
}

/// One list: a fan of its first posters, its name, how many items and when it changed.
private struct ListRow: View {
    let section: ListSection

    private var destination: ListsNavigationDestination {
        switch section.type {
        case .favorites: .favorites
        case .watchlist: .watchlist
        case .custom(let list): .customList(id: list.id, title: list.name)
        }
    }

    private var summary: String {
        let count = MediaFormat.itemCount(section.count)
        guard let updated = section.updatedText() else { return count }
        return "\(count) · updated \(updated)"
    }

    var body: some View {
        NavigationLink(value: destination) {
            HStack(spacing: 14) {
                PosterFan(paths: section.posterPaths, systemImage: icon)
                VStack(alignment: .leading, spacing: 3) {
                    Text(section.type.title)
                        .font(.headline)
                        .foregroundStyle(.primary)
                    if section.count == 0 {
                        Text("Add titles with the bookmark on any title page.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    } else {
                        Text(summary)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .padding(.vertical, 4)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(section.type.title), \(section.count == 0 ? "empty" : summary)")
        }
    }

    private var icon: String {
        switch section.type {
        case .watchlist: "bookmark.fill"
        case .favorites: "heart.fill"
        case .custom: "list.bullet"
        }
    }
}

/// Up to three posters fanned out, or an icon for an empty list.
private struct PosterFan: View {
    let paths: [String]
    let systemImage: String

    var body: some View {
        ZStack(alignment: .leading) {
            if paths.isEmpty {
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(.quaternary)
                    .frame(width: 40, height: 60)
                    .overlay {
                        Image(systemName: systemImage)
                            .foregroundStyle(.secondary)
                    }
            } else {
                ForEach(Array(paths.enumerated().reversed()), id: \.offset) { index, path in
                    CachedAsyncImage(url: TMDBConfig.imageURL(path: path, size: .w154)) { image in
                        image.resizable().aspectRatio(contentMode: .fill)
                    } placeholder: {
                        Rectangle().fill(.quaternary)
                    }
                    .frame(width: 40, height: 60)
                    .background(.quaternary)
                    .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                    .shadow(color: .black.opacity(0.25), radius: 2, x: 1, y: 1)
                    .offset(x: CGFloat(index) * 12)
                }
            }
        }
        .frame(width: 64, height: 60, alignment: .leading)
        .accessibilityHidden(true)
    }
}
