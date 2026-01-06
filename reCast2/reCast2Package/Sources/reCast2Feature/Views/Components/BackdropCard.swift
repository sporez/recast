import SwiftUI

struct BackdropCard: View {
    let title: String
    let backdropPath: String?
    let voteAverage: Double
    let releaseDate: String?
    let id: Int
    let type: MediaType
    
    var body: some View {
        NavigationLink(value: MediaDestination(id: id, type: type)) {
            ZStack(alignment: .bottomLeading) {
                // Background Image
                if let backdropPath, let url = TMDBConfig.imageURL(path: backdropPath, size: .w780) {
                    AsyncImage(url: url) { phase in
                        if let image = phase.image {
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                        } else if phase.error != nil {
                            Color.gray.opacity(0.3)
                        } else {
                            Color.gray.opacity(0.1)
                        }
                    }
                } else {
                    Color.gray.opacity(0.3)
                    Image(systemName: "film")
                        .font(.largeTitle)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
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
                        .lineLimit(1)
                    
                    HStack(spacing: 8) {
                        Label {
                            Text(String(format: "%.1f", voteAverage))
                                .font(.caption.weight(.medium))
                        } icon: {
                            Image(systemName: "star.fill")
                                .font(.caption2)
                                .foregroundStyle(.yellow)
                        }
                        
                        if let year = DateUtils.formatYear(releaseDate) {
                            Text("•")
                            Text(year)
                                .font(.caption)
                        }
                    }
                    .foregroundStyle(.white.opacity(0.9))
                }
                .padding()
            }
            .frame(width: 280, height: 160)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(.white.opacity(0.1), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.2), radius: 5, x: 0, y: 2)
        }
        .buttonStyle(.plain)
    }
}

// Helper for transparent color
extension Color {
    static let transparent = Color.black.opacity(0)
}
