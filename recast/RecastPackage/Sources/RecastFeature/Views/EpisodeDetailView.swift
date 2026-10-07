import SwiftUI

/// One episode: still, title, air date, runtime, rating, full synopsis, guest stars and
/// who directed and wrote it. Uses the season response, so it loads instantly.
struct EpisodeDetailView: View {
    let episode: Episode
    let seasonNumber: Int
    let seriesID: Int
    let seriesTitle: String
    private var settings = SettingsStore.shared

    init(episode: Episode, seasonNumber: Int, seriesID: Int, seriesTitle: String) {
        self.episode = episode
        self.seasonNumber = seasonNumber
        self.seriesID = seriesID
        self.seriesTitle = seriesTitle
    }

    private var source: CreditSource {
        CreditSource(id: seriesID, type: .tv, title: seriesTitle)
    }

    private var details: String? {
        var parts = [DateUtils.formattedDate(episode.airDate), MediaFormat.runtime(minutes: episode.runtime)].compactMap { $0 }
        if case .rated(let score) = ScoreDisplay(voteAverage: episode.voteAverage, voteCount: episode.voteCount) {
            parts.append("★ " + String(format: "%.1f", score))
        }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                EpisodeStill(path: episode.stillPath, isHidden: settings.spoilers.hideEpisodeThumbnails)

                VStack(alignment: .leading, spacing: 6) {
                    Text("Season \(seasonNumber) · Episode \(episode.episodeNumber)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    SpoilerText(text: episode.name.isEmpty ? "Episode \(episode.episodeNumber)" : episode.name,
                                isHidden: settings.spoilers.hideEpisodeTitles, label: "Episode title")
                        .font(.title2.weight(.bold))
                    if let details {
                        Text(details)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }

                if !episode.overview.isEmpty {
                    SpoilerText(text: episode.overview, isHidden: settings.spoilers.hideSummaries, label: "Summary")
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .lineSpacing(4)
                }

                KeyCrewView(lines: KeyCrew.lines(crew: episode.crew), source: source)

                if !episode.guestStars.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Guest Stars")
                            .font(.headline)
                            .accessibilityAddTraits(.isHeader)
                        ForEach(episode.guestStars) { guest in
                            GuestStarRow(guest: guest, source: source,
                                         hidesCharacter: settings.spoilers.hideCharacterNames)
                        }
                    }
                }
            }
            .padding()
        }
        .navigationTitle(settings.spoilers.hideEpisodeTitles || episode.name.isEmpty
                         ? "Episode \(episode.episodeNumber)" : episode.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// An episode still that can be hidden as a spoiler and revealed with a tap.
private struct EpisodeStill: View {
    let path: String?
    let isHidden: Bool
    @State private var isRevealed = false

    var body: some View {
        let hides = isHidden && !isRevealed
        ZStack {
            if hides {
                Rectangle()
                    .fill(.quaternary)
                    .overlay {
                        Label("Tap to show", systemImage: "eye.slash")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
            } else {
                CachedAsyncImage(url: TMDBConfig.imageURL(path: path, size: .w780)) { image in
                    image.resizable().aspectRatio(contentMode: .fill)
                } placeholder: {
                    Rectangle()
                        .fill(.quaternary)
                        .overlay(Image(systemName: "photo").foregroundStyle(.tertiary))
                }
            }
        }
        .aspectRatio(16 / 9, contentMode: .fit)
        .frame(maxWidth: .infinity)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .contentShape(Rectangle())
        .onTapGesture {
            if hides { isRevealed = true }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(hides ? "Episode image hidden to avoid spoilers" : "Episode image")
        .accessibilityAddTraits(hides ? .isButton : [])
        .accessibilityHint(hides ? "Double-tap to show" : "")
    }
}

private struct GuestStarRow: View {
    let guest: CastMember
    let source: CreditSource
    let hidesCharacter: Bool

    var body: some View {
        NavigationLink(value: MediaDestination.person(
            guest.id, context: source.context(role: guest.displayRole, episodeCount: nil))) {
            HStack(spacing: 12) {
                CachedAsyncImage(url: TMDBConfig.imageURL(path: guest.profilePath, size: .w185)) { image in
                    image.resizable().aspectRatio(contentMode: .fill)
                } placeholder: {
                    Circle()
                        .fill(.quaternary)
                        .overlay(Image(systemName: "person.fill").foregroundStyle(.tertiary))
                }
                .frame(width: 44, height: 44)
                .clipShape(Circle())

                VStack(alignment: .leading, spacing: 2) {
                    Text(guest.name)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.primary)
                    if !guest.displayRole.isEmpty {
                        SpoilerText(text: guest.displayRole, isHidden: hidesCharacter, label: "Character")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(.vertical, 6)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
