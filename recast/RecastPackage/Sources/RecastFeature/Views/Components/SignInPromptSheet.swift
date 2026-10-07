import SwiftUI

/// Asked when a signed-out user tries to save or rate: just the sign-in, not the whole
/// Account screen. Closes by itself once signed in.
struct SignInPromptSheet: View {
    private var authManager = AuthManager.shared
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Image(systemName: "bookmark.circle.fill")
                    .font(.system(size: 56))
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
                Text("Sign in to save titles")
                    .font(.title2.weight(.bold))
                Text("Your watchlist, favorites, ratings and lists are kept in your TMDB account.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 32)
            .padding(.top, 8)
            .frame(maxHeight: .infinity, alignment: .top)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                    }
                    .accessibilityLabel("Close")
                }
            }
            .safeAreaInset(edge: .bottom) {
                Button {
                    authManager.login()
                } label: {
                    Text("Sign In with TMDB")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.glassProminent)
                .controlSize(.large)
                .padding(.horizontal, 24)
                .padding(.bottom, 8)
            }
            .authErrorAlert()
            .onChange(of: authManager.isAuthenticated) { _, isSignedIn in
                if isSignedIn { dismiss() }
            }
        }
        .presentationDetents([.medium])
        .presentationDragIndicator(.visible)
    }
}
