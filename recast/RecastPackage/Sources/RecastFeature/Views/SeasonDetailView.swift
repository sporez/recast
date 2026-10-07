import SwiftUI

struct SeasonDetailView: View {
    let seriesId: Int
    let seasonNumber: Int
    let seriesTitle: String
    private var settings = SettingsStore.shared
    
    @State private var viewModel = SeasonDetailViewModel()
    @State private var isOverviewExpanded = false
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if let season = viewModel.season {
                    // Header
                    HStack(alignment: .top, spacing: 16) {
                        CachedAsyncImage(url: TMDBConfig.imageURL(path: season.posterPath)) { image in
                            image.resizable().aspectRatio(contentMode: .fill)
                        } placeholder: {
                            Rectangle().fill(Color.gray.opacity(0.3))
                        }
                        .frame(width: 100, height: 150)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .shadow(radius: 4)
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Text(seriesTitle)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            Text(season.name)
                                .font(.title2.bold())

                            let episodeCount = season.episodes?.count ?? 0
                            let details = [DateUtils.formattedDate(season.airDate),
                                           episodeCount > 0 ? (episodeCount == 1 ? "1 episode" : "\(episodeCount) episodes") : nil]
                                .compactMap { $0 }
                            if !details.isEmpty {
                                Text(details.joined(separator: " · "))
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .padding(.horizontal)

                    if let overview = season.overview, !overview.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            SpoilerText(text: overview, isHidden: settings.spoilers.hideSummaries, label: "Season summary")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .lineLimit(isOverviewExpanded ? nil : 4)
                            if !settings.spoilers.hideSummaries && overview.count > 220 {
                                Button(isOverviewExpanded ? "Less" : "More") {
                                    withAnimation(.easeInOut(duration: 0.2)) {
                                        isOverviewExpanded.toggle()
                                    }
                                }
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.primary)
                            }
                        }
                        .padding(.horizontal)
                    }
                    
                    Divider()
                        .padding(.horizontal)
                    
                    // Episodes
                    LazyVStack(spacing: 16) {
                        if let episodes = season.episodes {
                            ForEach(episodes) { episode in
                                NavigationLink(destination: EpisodeDetailView(episode: episode, seasonNumber: seasonNumber,
                                                                              seriesID: seriesId, seriesTitle: seriesTitle)) {
                                    EpisodeRowView(episode: episode, settings: settings.spoilers)
                                        .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(.horizontal)
                    
                } else if viewModel.isLoading {
                    ProgressView()
                        .frame(maxWidth: .infinity, minHeight: 300)
                } else if let error = viewModel.error {
                    DetailLoadErrorView(message: error) {
                        Task { await viewModel.load(seriesId: seriesId, seasonNumber: seasonNumber) }
                    }
                }
            }
            .padding(.vertical)
        }
        .navigationTitle(viewModel.season?.name ?? "Season \(seasonNumber)")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await viewModel.load(seriesId: seriesId, seasonNumber: seasonNumber)
        }
    }
}

struct EpisodeRowView: View {
    let episode: Episode
    let settings: SpoilerSettings
    /// One tap on any hidden part reveals the whole row's title, still and summary
    @State private var isRevealed = false

    private var hidesTitle: Bool { settings.hideEpisodeTitles && !isRevealed }
    private var hidesStill: Bool { settings.hideEpisodeThumbnails && !isRevealed }
    private var hidesSummary: Bool { settings.hideSummaries && !isRevealed }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                // Thumbnail
                ZStack {
                    if hidesStill {
                        Rectangle()
                            .fill(.quaternary)
                            .overlay {
                                Image(systemName: "eye.slash")
                                    .foregroundStyle(.secondary)
                            }
                            .contentShape(Rectangle())
                            .onTapGesture { withAnimation { isRevealed = true } }
                    } else {
                        CachedAsyncImage(url: TMDBConfig.imageURL(path: episode.stillPath, size: .w342)) { image in
                            image.resizable().aspectRatio(contentMode: .fill)
                        } placeholder: {
                            Rectangle().fill(.quaternary)
                                .overlay(Image(systemName: "photo").foregroundStyle(.secondary))
                        }
                    }
                }
                .frame(width: 120, height: 68)
                .clipShape(RoundedRectangle(cornerRadius: 8))

                VStack(alignment: .leading, spacing: 4) {
                    SpoilerText(text: episode.name.isEmpty ? "Episode \(episode.episodeNumber)" : "\(episode.episodeNumber). \(episode.name)",
                                isHidden: settings.hideEpisodeTitles, label: "Episode \(episode.episodeNumber) title",
                                revealed: $isRevealed)
                        .font(.headline)
                        .lineLimit(2)

                    let details = [DateUtils.formattedDate(episode.airDate), MediaFormat.runtime(minutes: episode.runtime)]
                        .compactMap { $0 }
                    if !details.isEmpty {
                        Text(details.joined(separator: " • "))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }

            if !episode.overview.isEmpty {
                SpoilerText(text: episode.overview, isHidden: settings.hideSummaries, label: "Summary", revealed: $isRevealed)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(3)
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityDescription)
        .spoilerRevealAction(isHiding: hidesTitle || hidesSummary || hidesStill, revealed: $isRevealed)
    }

    private var accessibilityDescription: String {
        var parts = [hidesTitle ? "Episode \(episode.episodeNumber)" : "Episode \(episode.episodeNumber), \(episode.name)"]
        if let airDate = DateUtils.formattedDate(episode.airDate) {
            parts.append(airDate)
        }
        if let runtime = episode.runtime {
            parts.append("\(runtime) minutes")
        }
        if !episode.overview.isEmpty {
            parts.append(hidesSummary ? "Summary hidden" : episode.overview)
        }
        return parts.joined(separator: ", ")
    }
}
