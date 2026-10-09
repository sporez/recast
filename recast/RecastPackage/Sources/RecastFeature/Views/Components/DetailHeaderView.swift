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
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .caption2) private var ringSize: CGFloat = 40

    var body: some View {
        // The content sets the height (at least 400 pt, more at large text sizes); the
        // backdrop fills whatever that is, at any width (iPad, Split View, landscape)
        content
            .padding(.horizontal)
            // Lines up with the page's centred column on wide screens
            .frame(maxWidth: 720, alignment: .leading)
            .padding(.top, 120)
            .padding(.bottom, 20)
            .frame(maxWidth: .infinity, minHeight: 400, alignment: .bottom)
            .background {
                ZStack {
                    Color.clear
                        .overlay { backdrop }
                        .clipped()
                    // Fades into the page background: a dark veil in dark mode, a light one in
                    // light mode, so the title always reads against it
                    LinearGradient(
                        stops: [
                            .init(color: .clear, location: 0),
                            .init(color: Color(uiColor: .systemBackground).opacity(0.4), location: 0.5),
                            .init(color: Color(uiColor: .systemBackground).opacity(0.8), location: 0.75),
                            .init(color: Color(uiColor: .systemBackground), location: 1)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                }
                .accessibilityHidden(true)
            }
    }

    @ViewBuilder
    private var backdrop: some View {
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

    /// Poster beside the title, or above it at accessibility text sizes
    private var layout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 16))
            : AnyLayout(HStackLayout(alignment: .bottom, spacing: 16))
    }

    private var content: some View {
        layout {
            PosterImage(path: posterPath, title: title)
                .frame(width: 100, height: 150)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .shadow(radius: 10)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 8) {
                Text(title)
                    .font(.title2.weight(.bold))
                    .accessibilityAddTraits(.isHeader)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .foregroundStyle(.primary)

                // Score beside the details line, or above it at accessibility text sizes
                let scoreLayout = dynamicTypeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
                    : AnyLayout(HStackLayout())
                scoreLayout {
                    if showsScore {
                        score
                    }

                    if let metaLine {
                        Text(metaLine)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                if let genres = genres {
                    Text(genres.map { $0.name }.joined(separator: ", "))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    @ViewBuilder
    private var score: some View {
        switch ScoreDisplay(voteAverage: voteAverage, voteCount: voteCount) {
        case .rated(let score):
            VStack(alignment: dynamicTypeSize.isAccessibilitySize ? .leading : .center, spacing: 2) {
                CircularRatingView(rating: score)
                    .frame(width: min(ringSize, 64), height: min(ringSize, 64))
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
}

struct CircularRatingView: View {
    let rating: Double
    @Environment(\.colorScheme) private var colorScheme
    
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
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .padding(4)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("TMDB user score")
        .accessibilityValue("\(Int((rating * 10).rounded())) percent")
    }
    
    var color: Color {
        if rating >= 7.0 { return .green }
        // Yellow fades on the light header; orange keeps the ring visible
        if rating >= 4.0 { return colorScheme == .dark ? .yellow : .orange }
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
