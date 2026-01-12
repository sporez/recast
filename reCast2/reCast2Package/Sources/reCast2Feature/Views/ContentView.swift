import SwiftUI

public struct ContentView: View {
    public init() {}

    public var body: some View {
        TabView {
            DiscoverView()
                .tabItem {
                    Image(systemName: "film")
                }
            
            SearchView()
                .tabItem {
                    Image(systemName: "magnifyingglass")
                }
            
            ListsView()
                .tabItem {
                    Image(systemName: "square.stack.3d.down.right")
                }
        }
        .task {
            // Fetch dynamic configuration (e.g. image base URL)
            await TMDBService.shared.fetchConfiguration()
        }
    }
}
