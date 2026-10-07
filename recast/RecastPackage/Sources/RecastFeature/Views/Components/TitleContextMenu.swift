import SwiftUI

/// Long-press actions for a movie or TV show: Add to List and Share. People get none.
struct TitleContextMenu: ViewModifier {
    let id: Int
    let type: MediaType
    let title: String

    @State private var showAddToList = false
    @State private var showLoginSheet = false

    func body(content: Content) -> some View {
        if type == .movie || type == .tv {
            content
                .contextMenu {
                    Button {
                        if AuthManager.shared.isAuthenticated {
                            showAddToList = true
                        } else {
                            showLoginSheet = true
                        }
                    } label: {
                        Label("Add to List", systemImage: "text.badge.plus")
                    }

                    ShareLink(item: TMDBConfig.webURL(for: type, id: id)) {
                        Label("Share", systemImage: "square.and.arrow.up")
                    }
                }
                .sheet(isPresented: $showAddToList) {
                    AddToListSheet(mediaId: id, mediaType: type, title: title)
                }
                .sheet(isPresented: $showLoginSheet) {
                    AccountView()
                }
        } else {
            content
        }
    }
}

extension View {
    func titleContextMenu(id: Int, type: MediaType, title: String) -> some View {
        modifier(TitleContextMenu(id: id, type: type, title: title))
    }
}
