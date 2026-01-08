import SwiftUI
import reCast2Feature

@main
struct reCast2App: App {
    init() {
        // Configure URLCache for HTTP-level caching
        // 50MB memory cache, 100MB disk cache
        let urlCache = URLCache(
            memoryCapacity: 50 * 1024 * 1024,
            diskCapacity: 100 * 1024 * 1024
        )
        URLCache.shared = urlCache
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
