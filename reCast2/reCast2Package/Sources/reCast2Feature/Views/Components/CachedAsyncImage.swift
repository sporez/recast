import SwiftUI

/// A simple cached image view that doesn't suffer from SwiftUI's AsyncImage cancellation issues
struct CachedAsyncImage<Content: View, Placeholder: View>: View {
    let url: URL?
    @ViewBuilder let content: (Image) -> Content
    @ViewBuilder let placeholder: () -> Placeholder

    @State private var image: UIImage?
    @State private var isLoading = false

    var body: some View {
        Group {
            if let image {
                content(Image(uiImage: image))
            } else {
                placeholder()
                    .task(id: url) {
                        await loadImage()
                    }
            }
        }
    }

    private func loadImage() async {
        guard let url, !isLoading else { return }

        // Check cache first
        if let cached = ImageCache.shared.get(url) {
            self.image = cached
            return
        }

        isLoading = true
        defer { isLoading = false }

        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            if let uiImage = UIImage(data: data) {
                ImageCache.shared.set(uiImage, for: url)
                self.image = uiImage
            }
        } catch {
            // Silently fail - placeholder will show
        }
    }
}

/// Simple in-memory image cache
final class ImageCache: @unchecked Sendable {
    static let shared = ImageCache()

    private let cache = NSCache<NSURL, UIImage>()
    private let lock = NSLock()

    private init() {
        cache.countLimit = 200
        cache.totalCostLimit = 100 * 1024 * 1024 // 100MB
    }

    func get(_ url: URL) -> UIImage? {
        lock.withLock {
            cache.object(forKey: url as NSURL)
        }
    }

    func set(_ image: UIImage, for url: URL) {
        lock.withLock {
            cache.setObject(image, forKey: url as NSURL)
        }
    }
}
