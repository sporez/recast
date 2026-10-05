import SwiftUI

public struct ContentView: View {
    public init() {}

    public var body: some View {
        TabView {
            DiscoverView()
                .tabItem {
                    Label("Discover", systemImage: "film")
                }
            
            SearchView()
                .tabItem {
                    Label("Search", systemImage: "magnifyingglass")
                }
            
            ListsView()
                .tabItem {
                    Label("Lists", systemImage: "square.stack.3d.down.right")
                }
        }
        .task {
            // Fetch dynamic configuration (e.g. image base URL)
            await TMDBService.shared.fetchConfiguration()
        }
    }
}
