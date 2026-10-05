import SwiftUI

@MainActor
class AddToListViewModel: ObservableObject {
    @Published var customLists: [TMDBList] = []
    @Published var isLoading = false
    @Published var error: String?
    @Published var successMessage: String?
    @Published var isFavorite = false
    @Published var isWatchlist = false
    
    let mediaId: Int
    let mediaType: MediaType
    
    init(mediaId: Int, mediaType: MediaType) {
        self.mediaId = mediaId
        self.mediaType = mediaType
    }
    
    func load() async {
        guard AuthManager.shared.currentUser != nil else { return }
        isLoading = true
        
        // Try to load v3 states if session is available
        if let sessionId = AuthManager.shared.sessionId {
            do {
                let states: AccountStates = try await TMDBService.shared.fetch(
                    mediaType == .movie ? .accountStatesMovie(id: mediaId, sessionId: sessionId) : .accountStatesTV(id: mediaId, sessionId: sessionId)
                )
                self.isFavorite = states.favorite
                self.isWatchlist = states.watchlist
            } catch {
                Log.data.error("Error loading account states: \(error.localizedDescription)")
            }
        }
        
        // Load custom lists (v4) - requires v4 account ID from authorization
        if let v4AccountId = AuthManager.shared.v4AccountId {
            do {
                let response: TMDBListResponse = try await TMDBService.shared.fetch(.v4AccountLists(accountId: v4AccountId))
                self.customLists = response.results
            } catch {
                Log.data.error("Error loading v4 lists: \(error.localizedDescription)")
            }
        }
        isLoading = false
    }
    
    func toggleFavorite() async {
        guard let user = AuthManager.shared.currentUser, let sessionId = AuthManager.shared.sessionId else { return }
        let newValue = !isFavorite
        isFavorite = newValue
        do {
            let _: StatusResponse = try await TMDBService.shared.post(
                endpoint: .markFavorite(accountId: user.id, sessionId: sessionId),
                body: FavoriteRequest(mediaType: mediaType.rawValue, mediaId: mediaId, favorite: newValue)
            )
            // Invalidate user cache so favorites list updates immediately
            await TMDBService.shared.invalidateUserCache()
        } catch {
            isFavorite = !newValue
        }
    }

    func toggleWatchlist() async {
        guard let user = AuthManager.shared.currentUser, let sessionId = AuthManager.shared.sessionId else { return }
        let newValue = !isWatchlist
        isWatchlist = newValue
        do {
            let _: StatusResponse = try await TMDBService.shared.post(
                endpoint: .addToWatchlist(accountId: user.id, sessionId: sessionId),
                body: WatchlistRequest(mediaType: mediaType.rawValue, mediaId: mediaId, watchlist: newValue)
            )
            // Invalidate user cache so watchlist updates immediately
            await TMDBService.shared.invalidateUserCache()
        } catch {
            isWatchlist = !newValue
        }
    }

    func addToList(_ list: TMDBList) async -> Bool {
        isLoading = true
        error = nil
        successMessage = nil
        do {
            let _: StatusResponse = try await TMDBService.shared.post(
                endpoint: .v4UpdateItems(listId: list.id),
                body: V4UpdateItemsRequest(items: [V4ListItemRequest(mediaType: mediaType.rawValue, mediaId: mediaId)])
            )
            self.successMessage = "Added to \(list.name)"
            // Invalidate user cache so custom lists update immediately
            await TMDBService.shared.invalidateUserCache()
            isLoading = false
            return true
        } catch {
            Log.data.error("Error adding to list: \(error.localizedDescription)")
            self.error = error.localizedDescription
            isLoading = false
            return false
        }
    }
}

struct AddToListSheet: View {
    let mediaId: Int
    let mediaType: MediaType
    let title: String
    
    @StateObject private var viewModel: AddToListViewModel
    @Environment(\.dismiss) private var dismiss
    
    init(mediaId: Int, mediaType: MediaType, title: String) {
        self.mediaId = mediaId
        self.mediaType = mediaType
        self.title = title
        _viewModel = StateObject(wrappedValue: AddToListViewModel(mediaId: mediaId, mediaType: mediaType))
    }
    
    var body: some View {
        NavigationStack {
            List {
                if let error = viewModel.error {
                    Section {
                        Text(error)
                            .foregroundStyle(.red)
                    }
                }
                
                if let successMessage = viewModel.successMessage {
                    Section {
                        Text(successMessage)
                            .foregroundStyle(.green)
                    }
                }
                
                Section("System Lists") {
                    Button {
                        Task { await viewModel.toggleFavorite() }
                    } label: {
                        Label(viewModel.isFavorite ? "Remove from Favorites" : "Add to Favorites", 
                              systemImage: viewModel.isFavorite ? "heart.fill" : "heart")
                            .foregroundStyle(viewModel.isFavorite ? .red : .primary)
                    }
                    
                    Button {
                        Task { await viewModel.toggleWatchlist() }
                    } label: {
                        Label(viewModel.isWatchlist ? "Remove from Watch Later" : "Add to Watch Later", 
                              systemImage: viewModel.isWatchlist ? "bookmark.fill" : "bookmark")
                            .foregroundStyle(viewModel.isWatchlist ? .blue : .primary)
                    }
                }
                
                if !viewModel.customLists.isEmpty {
                    Section("My Lists") {
                        ForEach(viewModel.customLists) { list in
                            Button {
                                Task { 
                                    let success = await viewModel.addToList(list)
                                    if success {
                                        dismiss()
                                    }
                                }
                            } label: {
                                HStack {
                                    Label(list.name, systemImage: "list.bullet")
                                    Spacer()
                                    Text("\(list.itemCount) items")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .foregroundStyle(.primary)
                        }
                    }
                }
            }
            .navigationTitle("Add to List")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .task {
                await viewModel.load()
            }
        }
        .presentationDetents([.medium, .large])
    }
}
