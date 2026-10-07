import SwiftUI

/// Whether screens are showing saved data because TMDB can't be reached. `TMDBService`
/// sets it when it serves an expired cached response and clears it on the next request
/// that gets through.
@MainActor @Observable
final class NetworkStatus {
    static let shared = NetworkStatus()

    private(set) var isShowingSavedData = false

    init() {
        #if DEBUG
        // Screen tours pass this to see the banner without going offline
        isShowingSavedData = UserDefaults.standard.volatileDomain(forName: UserDefaults.argumentDomain)["uitest-offline"] != nil
        #endif
    }

    func servedSavedData() {
        isShowingSavedData = true
    }

    func requestSucceeded() {
        if isShowingSavedData {
            isShowingSavedData = false
        }
    }
}

/// "Offline: showing saved data", floating above the tab bar while it applies.
private struct OfflineBanner: ViewModifier {
    private var status = NetworkStatus.shared

    func body(content: Content) -> some View {
        content
            .safeAreaInset(edge: .bottom) {
                if status.isShowingSavedData {
                    Label("Offline: showing saved data", systemImage: "wifi.slash")
                        .font(.footnote.weight(.medium))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .glassEffect(.regular, in: .capsule)
                        .padding(.bottom, 8)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .animation(.default, value: status.isShowingSavedData)
            .onChange(of: status.isShowingSavedData) { _, isOffline in
                if isOffline {
                    AccessibilityNotification.Announcement("Offline, showing saved data").post()
                }
            }
    }
}

extension View {
    func offlineBanner() -> some View {
        modifier(OfflineBanner())
    }
}
