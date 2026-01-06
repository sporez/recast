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
            
            FavoritesView()
                .tabItem {
                    Image(systemName: "heart")
                }
        }
    }
}
