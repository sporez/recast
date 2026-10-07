import SwiftUI

/// "Details": release date, status, original title, studios, budget and so on.
struct TitleFactsSection: View {
    let facts: [TitleSummary.Fact]

    var body: some View {
        if !facts.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text("Details")
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                ForEach(facts) { fact in
                    InfoRowView(label: fact.label, value: fact.value)
                }
            }
        }
    }
}

/// Opens spoiler settings; sits under the cast row because it mostly affects cast and episodes.
struct SpoilerSettingsButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label("Spoiler Settings", systemImage: "eye.slash")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .buttonStyle(.plain)
        .frame(minHeight: 44)
    }
}

/// A show's seasons, regular seasons first and Specials last.
struct SeasonsStrip: View {
    let show: TVShow
    let seasons: [Season]
    /// Season the strip is scrolled to; ongoing shows start at the newest aired season
    @State private var scrollID: Int?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Seasons")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: 16) {
                    ForEach(seasons.displayOrder) { season in
                        NavigationLink(destination: SeasonDetailView(seriesId: show.id, seasonNumber: season.seasonNumber, seriesTitle: show.name)) {
                            VStack {
                                CachedAsyncImage(url: TMDBConfig.imageURL(path: season.posterPath)) { image in
                                    image.resizable().aspectRatio(contentMode: .fill)
                                } placeholder: {
                                    Rectangle().fill(.gray.opacity(0.3))
                                }
                                .frame(width: 100, height: 150)
                                .background(.quaternary)
                                .clipShape(RoundedRectangle(cornerRadius: 8))

                                Text(season.name)
                                    .font(.caption.weight(.medium))
                                    .lineLimit(1)
                                    .foregroundStyle(.primary)
                                if let episodes = MediaFormat.episodeCount(season.episodeCount) {
                                    Text(episodes)
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .frame(width: 100)
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel([season.name, season.episodeCount.flatMap { $0 > 0 ? "\($0) episodes" : nil }]
                                .compactMap { $0 }.joined(separator: ", "))
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("season.card")
                    }
                }
                .padding(.horizontal) // Line up with the heading, like the cast row
                .scrollTargetLayout()
            }
            .scrollPosition(id: $scrollID, anchor: .leading)
            .padding(.horizontal, -16) // Expand scroll
            .onAppear {
                if show.isOngoing, scrollID == nil {
                    scrollID = seasons.latestAired()?.id
                }
            }
        }
    }
}
