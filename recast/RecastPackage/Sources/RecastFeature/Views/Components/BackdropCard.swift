import SwiftUI

struct BackdropCard: View {
    let title: String
    let backdropPath: String?
    let posterPath: String?
    let voteAverage: Double
    let releaseDate: String?
    let id: Int
    let type: MediaType
    /// Taller at large text sizes so a two-line title still fits over the image
    @ScaledMetric(relativeTo: .headline) private var cardHeight: CGFloat = 160

    // Convenience init without posterPath for backwards compatibility
    init(title: String, backdropPath: String?, voteAverage: Double, releaseDate: String?, id: Int, type: MediaType) {
        self.title = title
        self.backdropPath = backdropPath
        self.posterPath = nil
        self.voteAverage = voteAverage
        self.releaseDate = releaseDate
        self.id = id
        self.type = type
    }

    init(title: String, backdropPath: String?, posterPath: String?, voteAverage: Double, releaseDate: String?, id: Int, type: MediaType) {
        self.title = title
        self.backdropPath = backdropPath
        self.posterPath = posterPath
        self.voteAverage = voteAverage
        self.releaseDate = releaseDate
        self.id = id
        self.type = type
    }

    private var imageURL: URL? {
        // Prefer backdrop, fall back to poster
        if let backdropPath, let url = TMDBConfig.imageURL(path: backdropPath, size: .w780) {
            return url
        }
        if let posterPath, let url = TMDBConfig.imageURL(path: posterPath, size: .w500) {
            return url
        }
        return nil
    }

    var body: some View {
        NavigationLink(value: MediaDestination(id: id, type: type,
                                               preview: MediaPreview(title: title, posterPath: posterPath,
                                                                     backdropPath: backdropPath, date: releaseDate))) {
            ZStack(alignment: .bottomLeading) {
                // Background Image - prefer backdrop, fall back to poster
                if let url = imageURL {
                    CachedAsyncImage(url: url) { image in
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                    } placeholder: {
                        Color.gray.opacity(0.1)
                    }
                } else {
                    Rectangle()
                        .fill(ArtworkFallback.tint(for: title).gradient)
                }
                
                // Gradient Overlay
                LinearGradient(
                    gradient: Gradient(colors: [.black.opacity(0.8), .transparent]),
                    startPoint: .bottom,
                    endPoint: .center
                )
                
                // Content
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.headline)
                        .fontWeight(.bold)
                        .foregroundStyle(.white)
                        .lineLimit(2)
                    
                    HStack(spacing: 8) {
                        if voteAverage > 0 {
                            Label {
                                Text(String(format: "%.1f", voteAverage))
                                    .font(.caption.weight(.medium))
                            } icon: {
                                Image(systemName: "star.fill")
                                    .font(.caption2)
                                    .foregroundStyle(.orange) // Same star colour as poster cards
                            }
                        }
                        
                        if let year = DateUtils.formatYear(releaseDate) {
                            if voteAverage > 0 {
                                Text("•")
                            }
                            Text(year)
                                .font(.caption)
                        }
                    }
                    .foregroundStyle(.white.opacity(0.9))
                }
                .padding()
            }
            .frame(width: 280, height: min(cardHeight, 260))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(.white.opacity(0.1), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.2), radius: 5, x: 0, y: 2)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(accessibilityDescription)
        }
        .buttonStyle(.plain)
    }
}

extension BackdropCard {
    var accessibilityDescription: String {
        var parts = [title, type == .tv ? "TV show" : "Movie"]
        if let year = DateUtils.formatYear(releaseDate) {
            parts.append(year)
        }
        if voteAverage > 0 {
            parts.append("rated \(String(format: "%.1f", voteAverage)) out of 10")
        }
        return parts.joined(separator: ", ")
    }
}

// Helper for transparent color
extension Color {
    static let transparent = Color.black.opacity(0)
}
