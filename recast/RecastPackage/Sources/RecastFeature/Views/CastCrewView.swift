import SwiftUI

/// Every cast and crew member for a title: cast first, then crew by department, searchable.
struct CastCrewView: View {
    @State private var viewModel: CastCrewViewModel
    @State private var query = ""
    private var settings = SettingsStore.shared

    init(source: CreditSource) {
        _viewModel = State(initialValue: CastCrewViewModel(source: source))
    }

    private var hidesTVDetails: (characters: Bool, episodes: Bool) {
        let isTV = viewModel.source.type == .tv
        return (isTV && settings.spoilers.hideCharacterNames, isTV && settings.spoilers.hideEpisodeCounts)
    }

    var body: some View {
        let sections = CastCrewSections.filter(viewModel.sections, query: query)
        List {
            ForEach(sections) { section in
                Section(section.title) {
                    ForEach(section.rows) { row in
                        NavigationLink(value: MediaDestination.person(
                            row.personID,
                            context: viewModel.source.context(role: row.role, episodeCount: row.episodeCount,
                                                              kind: row.isCast ? .cast : .crew))) {
                            CreditRowView(row: row,
                                          hidesRole: row.isCast && hidesTVDetails.characters,
                                          hidesEpisodes: hidesTVDetails.episodes)
                        }
                    }
                }
            }
        }
        .listStyle(.plain)
        .overlay {
            if viewModel.sections.isEmpty {
                if let error = viewModel.error {
                    ContentUnavailableView {
                        Label("Couldn't Load", systemImage: "exclamationmark.triangle")
                    } description: {
                        Text(error)
                    } actions: {
                        Button("Try Again") {
                            Task { await viewModel.load() }
                        }
                        .buttonStyle(.borderedProminent)
                    }
                } else if viewModel.isLoading {
                    ProgressView()
                } else {
                    ContentUnavailableView("No Cast or Crew", systemImage: "person.2",
                                           description: Text("TMDB doesn't list anyone for this title yet."))
                }
            } else if sections.isEmpty {
                ContentUnavailableView.search(text: query)
            }
        }
        .searchable(text: $query, prompt: "Name, character or job")
        .navigationTitle("Cast & Crew")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await viewModel.load()
        }
    }
}

private struct CreditRowView: View {
    let row: CreditRow
    let hidesRole: Bool
    let hidesEpisodes: Bool
    @State private var isRevealed = false

    private var visibleDetails: String? {
        let parts = [row.role, MediaFormat.episodeCount(row.episodeCount)].compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    /// Something in the details line is a spoiler; one tap reveals the whole line
    private var hasHiddenDetail: Bool {
        (hidesRole && row.role != nil) || (hidesEpisodes && row.episodeCount != nil)
    }

    var body: some View {
        HStack(spacing: 12) {
            CachedAsyncImage(url: TMDBConfig.imageURL(path: row.profilePath, size: .w185)) { image in
                image.resizable().aspectRatio(contentMode: .fill)
            } placeholder: {
                Circle()
                    .fill(.quaternary)
                    .overlay(Image(systemName: "person.fill").foregroundStyle(.tertiary))
            }
            .frame(width: 44, height: 44)
            .clipShape(Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(row.name)
                    .font(.subheadline.weight(.medium))
                    .lineLimit(2)
                if let visibleDetails {
                    SpoilerText(text: visibleDetails, isHidden: hasHiddenDetail, label: "Role", revealed: $isRevealed)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(hasHiddenDetail && !isRevealed ? row.name : [row.name, visibleDetails].compactMap { $0 }.joined(separator: ", "))
        .spoilerRevealAction(isHiding: hasHiddenDetail && !isRevealed, revealed: $isRevealed)
    }
}
