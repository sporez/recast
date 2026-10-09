import SwiftUI

/// Stand-ins for missing artwork: a tinted title card for titles without a poster and
/// initials for people without a photo. The tint comes from the text, so a title or person
/// always gets the same colour.
enum ArtworkFallback {
    /// "MP" for Matthew Perry, "C" for Cher.
    nonisolated static func initials(for name: String) -> String {
        let words = name.split(whereSeparator: { $0.isWhitespace }).filter { $0.first?.isLetter == true || $0.first?.isNumber == true }
        guard let first = words.first?.first else { return "" }
        guard words.count > 1, let last = words.last?.first else { return String(first).uppercased() }
        return (String(first) + String(last)).uppercased()
    }

    /// A stable hue in 0..<1 (String.hashValue changes between launches, so this doesn't use it).
    nonisolated static func hue(for text: String) -> Double {
        let hash = text.unicodeScalars.reduce(UInt32(5381)) { ($0 &<< 5) &+ $0 &+ $1.value }
        return Double(hash % 360) / 360
    }

    /// Muted enough for white text in light and dark mode.
    static func tint(for text: String) -> Color {
        Color(hue: hue(for: text), saturation: 0.45, brightness: 0.5)
    }
}

/// A title card shown where a poster would be: the title and year on a tint, or just the
/// first letter in small thumbnails.
struct TitleArtworkCard: View {
    enum Style {
        case full, thumbnail
    }

    let title: String
    var year: String?
    var style: Style = .full

    var body: some View {
        ZStack {
            Rectangle().fill(ArtworkFallback.tint(for: title).gradient)
            switch style {
            case .full:
                VStack(spacing: 4) {
                    Text(title)
                        .font(.footnote.weight(.semibold))
                        .lineLimit(5)
                        .minimumScaleFactor(0.6)
                    if let year {
                        Text(year)
                            .font(.caption2)
                            .opacity(0.8)
                    }
                }
                .multilineTextAlignment(.center)
                .padding(8)
            case .thumbnail:
                Text(title.first.map { String($0).uppercased() } ?? "")
                    .font(.title3.weight(.semibold))
            }
        }
        .foregroundStyle(.white)
        // Artwork, not reading text: it stays inside the poster frame at any text size
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .accessibilityHidden(true)
    }
}

/// Initials on a tint, shown where a profile photo would be. The caller clips it.
struct InitialsAvatar: View {
    let name: String

    var body: some View {
        ZStack {
            Rectangle().fill(ArtworkFallback.tint(for: name).gradient)
            Text(ArtworkFallback.initials(for: name))
                .font(.title.weight(.semibold))
                .minimumScaleFactor(0.3)
                .lineLimit(1)
                .padding(6)
                .foregroundStyle(.white)
        }
        .accessibilityHidden(true)
    }
}

/// A poster, or a title card when the title has none.
struct PosterImage: View {
    let path: String?
    let title: String
    var year: String?
    var type: MediaType?
    var size: TMDBConfig.ImageSize = .w500
    var style: TitleArtworkCard.Style = .full

    var body: some View {
        if let url = TMDBConfig.imageURL(path: path, size: size) {
            CachedAsyncImage(url: url) { image in
                image.resizable().aspectRatio(contentMode: .fill)
            } placeholder: {
                // Static rather than a spinner, which would spin forever if the image fails
                Rectangle()
                    .fill(.quaternary)
                    .overlay {
                        if let type {
                            Image(systemName: type == .tv ? "tv" : "film")
                                .foregroundStyle(.tertiary)
                        }
                    }
            }
        } else {
            TitleArtworkCard(title: title, year: year, style: style)
        }
    }
}

/// A profile photo, or initials when the person has none.
struct ProfileImage: View {
    let path: String?
    let name: String
    var size: TMDBConfig.ImageSize = .w185

    var body: some View {
        if let url = TMDBConfig.imageURL(path: path, size: size) {
            CachedAsyncImage(url: url) { image in
                image.resizable().aspectRatio(contentMode: .fill)
            } placeholder: {
                Rectangle()
                    .fill(.quaternary)
                    .overlay(Image(systemName: "person.fill").foregroundStyle(.tertiary))
            }
        } else {
            InitialsAvatar(name: name)
        }
    }
}
