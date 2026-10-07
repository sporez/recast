import SwiftUI

/// Long-press actions for a movie or TV show: Add to List and Share. People get none.
struct TitleContextMenu: ViewModifier {
    let id: Int
    let type: MediaType
    let title: String
    /// Inside a list: "Remove from <list>"
    var removeTitle: String?
    var onRemove: (() -> Void)?

    @State private var showAddToList = false
    @State private var showLoginSheet = false
    @State private var savedCount = 0
    @State private var saveError: String?

    func body(content: Content) -> some View {
        if type == .movie || type == .tv {
            content
                .contextMenu {
                    Button {
                        quickSave(to: .watchlist, name: "Watchlist")
                    } label: {
                        Label("Add to Watchlist", systemImage: "bookmark")
                    }

                    Button {
                        quickSave(to: .favorites, name: "Favorites")
                    } label: {
                        Label("Add to Favorites", systemImage: "heart")
                    }

                    Button {
                        if AuthManager.shared.isAuthenticated {
                            showAddToList = true
                        } else {
                            showLoginSheet = true
                        }
                    } label: {
                        Label("Add to List…", systemImage: "text.badge.plus")
                    }

                    ShareLink(item: TMDBConfig.webURL(for: type, id: id)) {
                        Label("Share", systemImage: "square.and.arrow.up")
                    }

                    if let onRemove, let removeTitle {
                        Divider()
                        Button(role: .destructive, action: onRemove) {
                            Label(removeTitle, systemImage: "minus.circle")
                        }
                    }
                }
                .sheet(isPresented: $showAddToList) {
                    AddToListSheet(mediaId: id, mediaType: type, title: title)
                }
                .sheet(isPresented: $showLoginSheet) {
                    SignInPromptSheet()
                }
                .sensoryFeedback(.success, trigger: savedCount)
                .alert("Couldn't Save", isPresented: Binding(get: { saveError != nil }, set: { if !$0 { saveError = nil } })) {
                    Button("OK", role: .cancel) {}
                } message: {
                    Text(saveError ?? "")
                }
        } else {
            content
        }
    }
}

extension TitleContextMenu {
    private func quickSave(to target: ListEditing.Target, name: String) {
        guard AuthManager.shared.isAuthenticated, let session = AccountSession.current else {
            showLoginSheet = true
            return
        }
        let id = self.id
        let type = self.type
        let title = self.title
        Task {
            do {
                try await ListEditing.add(id: id, type: type, to: target, session: session, client: TMDBService.shared)
                savedCount += 1
                AccessibilityNotification.Announcement("Added \(title) to \(name)").post()
            } catch {
                saveError = "Couldn't add \(title) to \(name). \(error.localizedDescription)"
            }
        }
    }
}

extension View {
    func titleContextMenu(id: Int, type: MediaType, title: String,
                          removeTitle: String? = nil, onRemove: (() -> Void)? = nil) -> some View {
        modifier(TitleContextMenu(id: id, type: type, title: title, removeTitle: removeTitle, onRemove: onRemove))
    }
}
