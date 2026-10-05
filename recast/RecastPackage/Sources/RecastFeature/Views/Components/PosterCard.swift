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
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .caption2) private var badgeFontSize: CGFloat = 8
    @ScaledMetric(relativeTo: .footnote) private var textAreaHeight: CGFloat = 60
    @ScaledMetric(relativeTo: .footnote) private var compactTextAreaHeight: CGFloat = 50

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
                CachedAsyncImage(url: TMDBConfig.imageURL(path: posterPath)) { image in
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                } placeholder: {
                    // Static icon rather than a spinner, which would spin forever if the image fails
                    Rectangle()
                        .fill(.ultraThinMaterial)
                        .overlay {
                            Image(systemName: type == .tv ? "tv" : "film")
                                .font(.title2)
                                .foregroundStyle(.tertiary)
                        }
                }
                .modifier(CardFrameModifier(fixedWidth: fixedWidth))
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .shadow(color: .black.opacity(0.2), radius: 8, x: 0, y: 4)
                
                // Title & Rating
                VStack(alignment: .leading, spacing: 2) {
                    // At accessibility text sizes the badge moves below the title so the title stays readable
                    let titleLayout = dynamicTypeSize.isAccessibilitySize
                        ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                        : AnyLayout(HStackLayout(alignment: .top, spacing: 4))
                    titleLayout {
                        Text(title)
                            .font(.footnote.weight(.medium))
                            .lineLimit(subtitle != nil || showRating ? 2 : 3)
                            .multilineTextAlignment(.leading)
                            .foregroundStyle(.primary)
                        
                        if showMediaType {
                            if !dynamicTypeSize.isAccessibilitySize {
                                Spacer(minLength: 0)
                            }
                            Text(type == .movie ? "MOVIE" : "TV")
                                .font(.system(size: badgeFontSize, weight: .bold))
                                .lineLimit(1)
                                .fixedSize()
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

                    // Unrated titles have a 0 average; showing "0.0" reads as a terrible score
                    if showRating && voteAverage > 0 {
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
                // Minimum keeps grid rows aligned; grows with larger text sizes
                .frame(minHeight: isCompact ? compactTextAreaHeight : textAreaHeight, alignment: .top)
            }
            .frame(width: fixedWidth)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(accessibilityDescription)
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
            
            ShareLink(item: TMDBConfig.webURL(for: type, id: id)) {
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

extension PosterCard {
    var accessibilityDescription: String {
        var parts = [title, type == .tv ? "TV show" : "Movie"]
        if let subtitle {
            parts.append(subtitle)
        }
        if showRating && voteAverage > 0 {
            parts.append("rated \(String(format: "%.1f", voteAverage)) out of 10")
        }
        return parts.joined(separator: ", ")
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
        case .mixed:
            // Mixed sections must pass each item's real type
            assertionFailure("MediaDestination needs a concrete media type")
            self = .movie(id)
        }
    }
}
