import SwiftUI

struct PosterCard: View {
    let title: String
    let subtitle: String?
    let posterPath: String?
    let voteAverage: Double
    let releaseDate: String?
    let type: MediaType
    let id: Int
    let fixedWidth: CGFloat? // Optional fixed width for horizontal lists
    let showRating: Bool
    
    @ObservedObject private var favoritesManager = FavoritesManager.shared
    
    init(title: String, subtitle: String? = nil, posterPath: String?, voteAverage: Double, releaseDate: String? = nil, type: MediaType, id: Int, fixedWidth: CGFloat? = nil, showRating: Bool = true) {
        self.title = title
        self.subtitle = subtitle
        self.posterPath = posterPath
        self.voteAverage = voteAverage
        self.releaseDate = releaseDate
        self.type = type
        self.id = id
        self.fixedWidth = fixedWidth
        self.showRating = showRating
    }
    
    var body: some View {
        NavigationLink(value: MediaDestination(id: id, type: type)) {
            VStack(alignment: .leading, spacing: 8) {
                // Poster Image
                AsyncImage(url: TMDBConfig.imageURL(path: posterPath)) { phase in
                    switch phase {
                    case .empty:
                        Rectangle()
                            .fill(.ultraThinMaterial)
                            .overlay {
                                ProgressView()
                            }
                    case .success(let image):
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                    case .failure(let error):
                        let _ = print("PosterCard Image Error: \(error.localizedDescription) for path: \(posterPath ?? "nil")")
                        Rectangle()
                            .fill(.thinMaterial)
                            .overlay {
                                Image(systemName: "film")
                                    .font(.largeTitle)
                                    .foregroundStyle(.secondary)
                            }
                    @unknown default:
                        EmptyView()
                    }
                }
                .modifier(CardFrameModifier(fixedWidth: fixedWidth))
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .shadow(color: .black.opacity(0.2), radius: 8, x: 0, y: 4)
                
                // Title & Rating
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.footnote.weight(.medium))
                        .lineLimit(subtitle != nil || showRating ? 2 : 3)
                        .multilineTextAlignment(.leading)
                        .foregroundStyle(.primary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    
                    if showRating {
                        HStack(spacing: 4) {
                            Image(systemName: "star.fill")
                                .font(.caption2)
                                .foregroundStyle(.orange)
                            Text(String(format: "%.1f", voteAverage))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    
                    if let subtitle = subtitle {
                        Text(subtitle)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .frame(height: 60, alignment: .top) // Fixed height for potential 4 lines (Title x2, Rating, Subtitle)
            }
            .frame(width: fixedWidth)
        }
        .buttonStyle(PlainButtonStyle())
        .contextMenu {
            let isFav = favoritesManager.isFavorite(id: id, type: type)
            
            Button {
                let item = FavoriteItem(id: id, type: type, title: title, posterPath: posterPath, voteAverage: voteAverage, releaseDate: releaseDate)
                favoritesManager.toggle(item)
            } label: {
                Label(isFav ? "Remove from Favorites" : "Add to Favorites", systemImage: isFav ? "heart.slash" : "heart")
            }
            
            ShareLink(item: URL(string: "https://www.themoviedb.org/\(type.rawValue)/\(id)")!) {
                Label("Share", systemImage: "square.and.arrow.up")
            }
        }
    }
}

// Helper modifier to handle conditional frame cleanly
struct CardFrameModifier: ViewModifier {
    let fixedWidth: CGFloat?
    
    func body(content: Content) -> some View {
        if let width = fixedWidth {
            content
                .frame(width: width, height: width * 1.5) // 2:3 Ratio (140 * 1.5 = 210)
        } else {
            content
                .aspectRatio(2/3, contentMode: .fit)
                .frame(maxWidth: .infinity)
        }
    }
}

// Helper for Navigation
enum MediaDestination: Hashable {
    case movie(Int)
    case tv(Int)
    case person(Int)
    
    init(id: Int, type: MediaType) {
        switch type {
        case .movie: self = .movie(id)
        case .tv: self = .tv(id)
        case .person: self = .person(id)
        }
    }
}
