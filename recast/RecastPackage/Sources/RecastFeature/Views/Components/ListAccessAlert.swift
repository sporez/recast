import SwiftUI

/// Explains that creating or changing lists needs list access, and offers the next step:
/// authorize (when the v4 token is set) or open Account to add the token.
private struct ListAccessAlert: ViewModifier {
    @Binding var isPresented: Bool
    @State private var showAccount = false

    private var hasToken: Bool { !TMDBConfig.v4AccessToken.isEmpty }

    func body(content: Content) -> some View {
        content
            .alert("Lists Need Access", isPresented: $isPresented) {
                if hasToken {
                    Button("Authorize") { AuthManager.shared.authorizeV4WriteAccess() }
                } else {
                    Button("Open Account") { showAccount = true }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                if hasToken {
                    Text("Allow Recast to create and edit your TMDB lists. You'll approve it on TMDB.")
                } else {
                    Text("Creating and editing lists needs your TMDB access token (v4). Add it under API Configuration in Account.")
                }
            }
            .sheet(isPresented: $showAccount) {
                AccountView()
            }
    }
}

extension View {
    func listAccessAlert(isPresented: Binding<Bool>) -> some View {
        modifier(ListAccessAlert(isPresented: isPresented))
    }
}
