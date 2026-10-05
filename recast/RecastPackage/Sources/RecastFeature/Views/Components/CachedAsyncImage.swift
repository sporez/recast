import SwiftUI
import UIKit

/// Loads a remote image with an in-memory cache (backed by URLCache on disk).
/// Unlike AsyncImage, cached images appear immediately when cells are reused.
struct CachedAsyncImage<Content: View, Placeholder: View>: View {
    let url: URL?
    @ViewBuilder let content: (Image) -> Content
    @ViewBuilder let placeholder: () -> Placeholder

    @State private var image: UIImage?

    init(url: URL?,
         @ViewBuilder content: @escaping (Image) -> Content,
         @ViewBuilder placeholder: @escaping () -> Placeholder) {
        self.url = url
        self.content = content
        self.placeholder = placeholder
        // Show a cached image on the first frame instead of flashing the placeholder
        _image = State(initialValue: url.flatMap { ImageCache.shared.get($0) })
    }

    var body: some View {
        Group {
            if let image {
                content(Image(uiImage: image))
            } else {
                placeholder()
            }
        }
        // Attached to the container so a changed URL (e.g. a reused cell) reloads
        .task(id: url) {
            await loadImage()
        }
    }

    private func loadImage() async {
        guard let url else {
            image = nil
            return
        }
        if let cached = ImageCache.shared.get(url) {
            image = cached
            return
        }

        // Don't keep showing the previous URL's image while the new one loads
        image = nil
        guard let loaded = await ImageCache.shared.load(url), !Task.isCancelled else { return }
        image = loaded
    }
}

/// In-memory image cache with a byte-cost limit.
final class ImageCache: @unchecked Sendable {
    static let shared = ImageCache()

    private let cache = NSCache<NSURL, UIImage>()

    private init() {
        cache.countLimit = 300
        cache.totalCostLimit = 100 * 1024 * 1024 // 100MB of decoded pixels
    }

    func get(_ url: URL) -> UIImage? {
        cache.object(forKey: url as NSURL)
    }

    func set(_ image: UIImage, for url: URL) {
        let pixelBytes = Int(image.size.width * image.scale * image.size.height * image.scale * 4)
        cache.setObject(image, forKey: url as NSURL, cost: pixelBytes)
    }

    /// Downloads and decodes off the main thread; returns nil on any failure.
    func load(_ url: URL) async -> UIImage? {
        do {
            let (data, response) = try await URLSession.shared.data(from: url)
            if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
                return nil
            }
            guard let decoded = await UIImage(data: data)?.byPreparingForDisplay() else { return nil }
            set(decoded, for: url)
            return decoded
        } catch {
            return nil
        }
    }
}
