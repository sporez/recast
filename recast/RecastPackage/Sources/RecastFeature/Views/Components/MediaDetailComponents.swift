import SwiftUI

/// Toolbar menu for favorites, watchlist and custom lists on detail screens.
struct MediaListMenu: View {
    let account: MediaAccountModel
    let onLoginRequired: () -> Void
    @ObservedObject private var authManager = AuthManager.shared

    var body: some View {
        if authManager.isAuthenticated {
            Menu {
                Section {
                    Button {
                        Task { await account.toggleFavorite() }
                    } label: {
                        Label(account.isFavorite ? "Remove from Favorites" : "Add to Favorites",
                              systemImage: account.isFavorite ? "heart.fill" : "heart")
                    }
                    .disabled(account.isPending(.favorite))

                    Button {
                        Task { await account.toggleWatchlist() }
                    } label: {
                        Label(account.isWatchlist ? "Remove from Watch Later" : "Add to Watch Later",
                              systemImage: account.isWatchlist ? "bookmark.fill" : "bookmark")
                    }
                    .disabled(account.isPending(.watchlist))
                }

                if !account.customLists.isEmpty {
                    Section("Custom Lists") {
                        ForEach(account.customLists) { list in
                            Button {
                                Task { await account.toggleListMembership(list) }
                            } label: {
                                Label(account.isInList(list.id) ? "Remove from \(list.name)" : "Add to \(list.name)",
                                      systemImage: account.isInList(list.id) ? "checkmark.circle.fill" : "plus.circle")
                            }
                            .disabled(account.isPending(.list(list.id)))
                        }
                    }
                }
            } label: {
                Image(systemName: account.isInAnyList ? "checkmark.circle.fill" : "plus.circle")
                    .foregroundStyle(.white)
            }
            .accessibilityLabel(account.isInAnyList ? "Saved to your lists" : "Add to a list")
        } else {
            Button(action: onLoginRequired) {
                Image(systemName: "plus.circle")
                    .foregroundStyle(.white)
            }
            .accessibilityLabel("Sign in to add to lists")
        }
    }
}

/// Full-screen error with a retry button for when a detail screen can't load.
struct DetailLoadErrorView: View {
    let message: String
    let retry: () -> Void

    var body: some View {
        ContentUnavailableView {
            Label("Couldn't Load", systemImage: "exclamationmark.triangle")
        } description: {
            Text(message)
        } actions: {
            Button("Try Again", action: retry)
                .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, minHeight: 400)
        .padding(.top, 60)
    }
}

/// Shows an account action's success or error message briefly at the top of the screen.
private struct AccountToastModifier: ViewModifier {
    let account: MediaAccountModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var message: String? {
        account.errorMessage ?? account.successMessage
    }

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .top) {
                if let message {
                    let isError = account.errorMessage != nil
                    Label(message, systemImage: isError ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                        .font(.subheadline.bold())
                        .foregroundStyle(isError ? AnyShapeStyle(.red) : AnyShapeStyle(.primary))
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(.ultraThinMaterial, in: Capsule())
                        .padding(.horizontal)
                        .padding(.top, 100)
                        .transition(reduceMotion ? .opacity : .move(edge: .top).combined(with: .opacity))
                        .task(id: message) {
                            AccessibilityNotification.Announcement(message).post()
                            try? await Task.sleep(for: .seconds(isError ? 4 : 2))
                            guard !Task.isCancelled else { return }
                            account.errorMessage = nil
                            account.successMessage = nil
                        }
            }
            }
            .animation(reduceMotion ? nil : .spring(), value: message)
    }
}

extension View {
    func accountToasts(_ account: MediaAccountModel) -> some View {
        modifier(AccountToastModifier(account: account))
    }
}

/// Presents AuthManager's sign-in, authorization and account errors, which would otherwise go unseen.
private struct AuthErrorAlertModifier: ViewModifier {
    @ObservedObject private var authManager = AuthManager.shared

    func body(content: Content) -> some View {
        content.alert(
            "Something Went Wrong",
            isPresented: Binding(
                get: { authManager.errorMessage != nil },
                set: { if !$0 { authManager.errorMessage = nil } }
            )
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(authManager.errorMessage ?? "")
        }
    }
}

extension View {
    func authErrorAlert() -> some View {
        modifier(AuthErrorAlertModifier())
    }
}
