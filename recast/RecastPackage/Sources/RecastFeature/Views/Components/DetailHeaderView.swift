import SwiftUI

struct DetailHeaderView: View {
    let title: String
    let backdropPath: String?
    let posterPath: String?
    let voteAverage: Double
    let voteCount: Int
    /// "2017 · 2h 11m · PG-13" or "1994–2004 · 10 Seasons · NBC"
    let metaLine: String?
    let genres: [Genre]?
    /// False while showing only the tapped card's preview, before the score is known
    var showsScore = true
    
    var body: some View {
        ZStack(alignment: .bottom) {
            // Backdrop: a flexible clear frame sized by the container, with the image
            // filling it, works for any width (iPad, Split View, landscape)
            Color.clear
                .frame(maxWidth: .infinity)
                .frame(height: 400)
                .overlay {
                    if backdropPath?.isEmpty == false {
                        CachedAsyncImage(url: TMDBConfig.imageURL(path: backdropPath, size: .w1280)) { image in
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                        } placeholder: {
                            Rectangle()
                                .fill(Color(uiColor: .systemGray6))
                        }
                    } else if posterPath?.isEmpty == false {
                        // No backdrop: the poster, blurred, fills the space
                        CachedAsyncImage(url: TMDBConfig.imageURL(path: posterPath, size: .w342)) { image in
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .blur(radius: 30)
                                .scaleEffect(1.3)
                        } placeholder: {
                            Rectangle()
                                .fill(Color(uiColor: .systemGray6))
                        }
                    } else {
                        Rectangle()
                            .fill(ArtworkFallback.tint(for: title).gradient)
                    }
                }
                .clipped()
                .accessibilityHidden(true)
            
            // Gradient Overlay
            LinearGradient(
                colors: [
                    .clear,
                    .black.opacity(0.4),
                    Color(uiColor: .systemBackground)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(maxWidth: .infinity)
            .frame(height: 400)
            .accessibilityHidden(true)
            
            // Content
            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .bottom, spacing: 16) {
                    // Poster
                    PosterImage(path: posterPath, title: title)
                        .frame(width: 100, height: 150)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .shadow(radius: 10)
                        .accessibilityHidden(true)
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text(title)
                            .font(.title2.weight(.bold))
                            .accessibilityAddTraits(.isHeader)
                            .lineLimit(4)
                            .minimumScaleFactor(0.65)
                            .multilineTextAlignment(.leading)
                            .foregroundStyle(.primary)
                        
                        HStack {
                            if showsScore {
                                switch ScoreDisplay(voteAverage: voteAverage, voteCount: voteCount) {
                                case .rated(let score):
                                    VStack(spacing: 2) {
                                        CircularRatingView(rating: score)
                                            .frame(width: 40, height: 40)
                                        Text(ScoreDisplay.voteCountText(voteCount))
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                            .fixedSize()
                                    }
                                case .tooFewVotes:
                                    Text("Not enough ratings")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                case .unrated:
                                    Text("No ratings yet")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            
                            if let metaLine {
                                Text(metaLine)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(3)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        
                        if let genres = genres {
                            Text(genres.map { $0.name }.joined(separator: ", "))
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(.horizontal)
            .padding(.bottom, 20)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(height: 400)
    }
}

struct CircularRatingView: View {
    let rating: Double
    
    var body: some View {
        ZStack {
            Circle()
                .stroke(lineWidth: 3)
                .opacity(0.3)
                .foregroundColor(.secondary)
            
            Circle()
                .trim(from: 0.0, to: CGFloat(min(rating / 10.0, 1.0)))
                .stroke(style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                .foregroundColor(color)
                .rotationEffect(Angle(degrees: 270.0))
            
            Text(String(format: "%.0f%%", rating * 10))
                .font(.caption2.weight(.bold))
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("TMDB user score")
        .accessibilityValue("\(Int((rating * 10).rounded())) percent")
    }
    
    var color: Color {
        if rating >= 7.0 { return .green }
        if rating >= 4.0 { return .yellow }
        return .red
    }
}

extension DetailHeaderView {
    /// The header drawn from a tapped card while the full details load.
    init(preview: MediaPreview) {
        self.init(title: preview.title, backdropPath: preview.backdropPath, posterPath: preview.posterPath,
                  voteAverage: 0, voteCount: 0, metaLine: DateUtils.formatYear(preview.date),
                  genres: nil, showsScore: false)
    }
}
