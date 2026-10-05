import SwiftUI

struct SeasonDetailView: View {
    let seriesId: Int
    let seasonNumber: Int
    let seriesTitle: String
    @State var spoilerSettings: SpoilerSettings
    
    @State private var viewModel = SeasonDetailViewModel()
    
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
                            Text(season.name)
                                .font(.title2.bold())
                            
                            if let airDate = season.airDate {
                                Text(DateUtils.formatDate(airDate))
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                            
                            if let overview = season.overview, !overview.isEmpty {
                                Text(overview)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(4)
                                    .redacted(reason: spoilerSettings.hideSummaries ? .placeholder : [])
                            }
                        }
                    }
                    .padding(.horizontal)
                    
                    Divider()
                        .padding(.horizontal)
                    
                    // Episodes
                    LazyVStack(spacing: 16) {
                        if let episodes = season.episodes {
                            ForEach(episodes) { episode in
                                EpisodeRowView(episode: episode, settings: spoilerSettings)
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
        .navigationTitle(seriesTitle)
        .navigationBarTitleDisplayMode(.inline)
        .task {
            spoilerSettings = SpoilerSettings.load()
            await viewModel.load(seriesId: seriesId, seasonNumber: seasonNumber)
        }
    }
}

struct EpisodeRowView: View {
    let episode: Episode
    let settings: SpoilerSettings
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                // Thumbnail
                ZStack {
                    if settings.hideEpisodeThumbnails {
                        Rectangle()
                            .fill(Color.gray.opacity(0.2))
                            .overlay {
                                Image(systemName: "eye.slash")
                                    .foregroundStyle(.secondary)
                            }
                    } else {
                        CachedAsyncImage(url: TMDBConfig.imageURL(path: episode.stillPath, size: .w342)) { image in
                            image.resizable().aspectRatio(contentMode: .fill)
                        } placeholder: {
                            Rectangle().fill(Color.gray.opacity(0.3))
                                .overlay(Image(systemName: "photo").foregroundStyle(.secondary))
                        }
                    }
                }
                .frame(width: 120, height: 68)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                
                VStack(alignment: .leading, spacing: 4) {
                    if settings.hideEpisodeTitles {
                        Text("Episode \(episode.episodeNumber)")
                            .font(.headline)
                        Text("Redacted Title")
                            .font(.subheadline)
                            .redacted(reason: .placeholder)
                    } else {
                        Text("\(episode.episodeNumber). \(episode.name)")
                            .font(.headline)
                            .lineLimit(2)
                    }
                    
                    HStack {
                        if let date = episode.airDate {
                            Text(DateUtils.formatDate(date))
                        }
                        if let runtime = episode.runtime {
                            Text("• \(runtime)m")
                        }
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
                
                Spacer()
            }
            
            if !episode.overview.isEmpty {
                if settings.hideSummaries {
                    Text(episode.overview)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .redacted(reason: .placeholder)
                } else {
                    Text(episode.overview)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(3)
                }
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityDescription)
    }

    private var accessibilityDescription: String {
        var parts = [settings.hideEpisodeTitles ? "Episode \(episode.episodeNumber)" : "Episode \(episode.episodeNumber), \(episode.name)"]
        if let airDate = episode.airDate {
            parts.append(DateUtils.formatDate(airDate))
        }
        if let runtime = episode.runtime {
            parts.append("\(runtime) minutes")
        }
        if !episode.overview.isEmpty {
            parts.append(settings.hideSummaries ? "Summary hidden" : episode.overview)
        }
        return parts.joined(separator: ", ")
    }
}
