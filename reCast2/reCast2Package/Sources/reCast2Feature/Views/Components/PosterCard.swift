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
    let showMediaType: Bool
    let isCompact: Bool

    @State private var showAddToList = false
    @State private var showLoginSheet = false

    init(title: String, subtitle: String? = nil, posterPath: String?, voteAverage: Double, releaseDate: String? = nil, type: MediaType, id: Int, fixedWidth: CGFloat? = nil, showRating: Bool = true, showMediaType: Bool = false, isCompact: Bool = false) {
        self.title = title
        self.subtitle = subtitle
        self.posterPath = posterPath
        self.voteAverage = voteAverage
        self.releaseDate = releaseDate
        self.type = type
        self.id = id
        self.fixedWidth = fixedWidth
        self.showRating = showRating
        self.showMediaType = showMediaType
        self.isCompact = isCompact
    }
    
    var body: some View {
        NavigationLink(value: MediaDestination(id: id, type: type)) {
            VStack(alignment: .leading, spacing: isCompact ? 4 : 8) {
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
                    HStack(alignment: .top, spacing: 4) {
                        Text(title)
                            .font(.footnote.weight(.medium))
                            .lineLimit(subtitle != nil || showRating ? 2 : 3)
                            .multilineTextAlignment(.leading)
                            .foregroundStyle(.primary)
                        
                        if showMediaType {
                            Spacer(minLength: 0)
                            Text(type == .movie ? "MOVIE" : "TV")
                                .font(.system(size: 7, weight: .bold))
                                .padding(.horizontal, 4)
                                .padding(.vertical, 2)
                                .background(Color.secondary.opacity(0.2))
                                .foregroundStyle(.secondary)
                                .clipShape(RoundedRectangle(cornerRadius: 4))
                                .padding(.top, 1)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    
                    if let subtitle = subtitle {
                        Text(subtitle)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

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
                }
                .frame(height: isCompact ? 50 : 60, alignment: .top) // Fixed height for text area
            }
            .frame(width: fixedWidth)
        }
        .buttonStyle(PlainButtonStyle())
        .contextMenu {
            Button {
                if AuthManager.shared.isAuthenticated {
                    showAddToList = true
                } else {
                    showLoginSheet = true
                }
            } label: {
                Label("Add to List", systemImage: "text.badge.plus")
            }
            
            ShareLink(item: URL(string: "https://www.themoviedb.org/\(type.rawValue)/\(id)")!) {
                Label("Share", systemImage: "square.and.arrow.up")
            }
        }
        .sheet(isPresented: $showAddToList) {
            AddToListSheet(mediaId: id, mediaType: type, title: title)
        }
        .sheet(isPresented: $showLoginSheet) {
            AccountView()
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
        case .mixed: self = .movie(id)  // Mixed items should use their actual type, not this initializer
        }
    }
}
