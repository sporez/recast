import SwiftUI

public struct ContentView: View {
    @State private var selectedTab: AppTab = .discover
    @State private var searchActivationToken = 0

    public init() {}

    public var body: some View {
        TabView(selection: selectionBinding) {
            DiscoverView()
                .offlineBanner()
                .tabItem {
                    Label("Discover", systemImage: "film")
                }
                .tag(AppTab.discover)
            
            SearchView(searchActivationToken: searchActivationToken)
                .offlineBanner()
                .tabItem {
                    Label("Search", systemImage: "magnifyingglass")
                }
                .tag(AppTab.search)
            
            ListsView()
                .offlineBanner()
                .tabItem {
                    Label("Lists", systemImage: "square.stack.3d.down.right")
                }
                .tag(AppTab.lists)
        }
        .dismissesKeyboardOnTap()
        .task {
            // Fetch dynamic configuration (e.g. image base URL)
            await TMDBService.shared.fetchConfiguration()
        }
    }

    /// Tapping the Search tab while it's already selected focuses the search field.
    private var selectionBinding: Binding<AppTab> {
        Binding(
            get: { selectedTab },
            set: { newValue in
                if newValue == .search && selectedTab == .search {
                    searchActivationToken += 1
                }
                selectedTab = newValue
            }
        )
    }
}

private enum AppTab {
    case discover
    case search
    case lists
}
