import SwiftUI

/// Toolbar save button on detail screens: tap toggles the watchlist; long-press opens the
/// full menu (favorites, watchlist, custom lists).
struct MediaListMenu: View {
    let account: MediaAccountModel
    let onLoginRequired: () -> Void
    var onListAccessRequired: () -> Void = {}
    private var authManager = AuthManager.shared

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
                        Label(account.isWatchlist ? "Remove from Watchlist" : "Add to Watchlist",
                              systemImage: account.isWatchlist ? "bookmark.fill" : "bookmark")
                    }
                    .disabled(account.isPending(.watchlist))
                }

                if !account.hasListAccess {
                    Section("Custom Lists") {
                        Button(action: onListAccessRequired) {
                            Label("Enable Lists…", systemImage: "list.bullet")
                        }
                    }
                } else if !account.customLists.isEmpty {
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
                Image(systemName: account.isWatchlist ? "bookmark.fill" : "bookmark")
            } primaryAction: {
                Task { await account.toggleWatchlist() }
            }
            .disabled(account.isPending(.watchlist))
            .accessibilityLabel("Watchlist")
            .accessibilityValue(account.isWatchlist ? "On your watchlist" : "Not on your watchlist")
            .accessibilityHint("Double-tap to add or remove. Touch and hold for favorites and lists.")
            .accessibilityIdentifier("detail.save")
        } else {
            Button(action: onLoginRequired) {
                Image(systemName: "bookmark")
            }
            .accessibilityLabel("Sign in to save to your watchlist")
            .accessibilityIdentifier("detail.save")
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
    private var authManager = AuthManager.shared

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

// MARK: - Shared detail sections

struct OverviewSection: View {
    let text: String
    /// Spoiler setting: redact visually and keep VoiceOver from reading it
    let isHidden: Bool
    @State private var isExpanded = false

    var body: some View {
        if !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            content
        }
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Overview")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            SpoilerText(text: text, isHidden: isHidden, label: "Overview")
                .font(.body)
                .foregroundStyle(.secondary)
                .lineSpacing(4)
                .lineLimit(isExpanded ? nil : 4)
            // Roughly four lines; shorter overviews show in full without a button
            if !isHidden && text.count > 280 {
                Button(isExpanded ? "Less" : "More") {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        isExpanded.toggle()
                    }
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
            }
        }
    }
}

struct TrailerButton: View {
    let video: Video?
    @Environment(\.openURL) private var openURL

    var body: some View {
        if let url = video?.youtubeURL {
            Button {
                // Opens in the YouTube app when it's installed, otherwise Safari
                openURL(url)
            } label: {
                HStack {
                    Image(systemName: "play.circle.fill")
                    Text("Watch Trailer")
                }
                .font(.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.blue)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
    }
}

/// "More" toolbar menu: share plus IMDb, Wikipedia and website links.
struct ExternalLinksMenu: View {
    let mediaType: MediaType
    let id: Int
    /// nil until the details have loaded
    let title: String?
    let imdbId: String?
    let homepage: String?
    @Binding var selectedURL: URL?

    var body: some View {
        Menu {
            ShareLink(item: TMDBConfig.webURL(for: mediaType, id: id)) {
                Label("Share", systemImage: "square.and.arrow.up")
            }

            Divider()

            if let title {
                if let imdbId {
                    link("Awards", systemImage: "trophy", url: "https://www.imdb.com/title/\(imdbId)/awards")
                    link("Parental Guidance", systemImage: "exclamationmark.shield", url: "https://www.imdb.com/title/\(imdbId)/parentalguide")
                    link("Technical Details", systemImage: "gearshape.2", url: "https://www.imdb.com/title/\(imdbId)/technical")
                }

                link("Wikipedia", systemImage: "book",
                     url: "https://en.wikipedia.org/wiki/Special:Search?search=\(title.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")")

                if let homepage, !homepage.isEmpty {
                    link("Website", systemImage: "safari", url: homepage)
                }
            }
        } label: {
            Image(systemName: "ellipsis.circle")
        }
        .accessibilityLabel("More")
        .accessibilityIdentifier("detail.more")
    }

    @ViewBuilder
    private func link(_ label: String, systemImage: String, url: String) -> some View {
        if let url = URL(string: url) {
            Button {
                selectedURL = url
            } label: {
                Label(label, systemImage: systemImage)
            }
        }
    }
}
