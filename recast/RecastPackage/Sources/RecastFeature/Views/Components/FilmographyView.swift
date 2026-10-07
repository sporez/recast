import SwiftUI

/// A person's credits by role (Acting, Directing, …), grouped by year with upcoming work first.
struct FilmographyView: View {
    let cast: [PersonCreditItem]
    let crew: [PersonCreditItem]
    let knownForDepartment: String?
    let spoilers: SpoilerSettings

    @State private var selectedDepartment: String?

    private var departments: [String] {
        Filmography.departments(cast: cast, crew: crew)
    }

    private var department: String? {
        selectedDepartment ?? Filmography.defaultDepartment(knownFor: knownForDepartment, in: departments)
    }

    var body: some View {
        if let department {
            VStack(alignment: .leading, spacing: 12) {
                Text("Filmography")
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)

                if departments.count > 1 {
                    departmentPicker(selection: department)
                }

                let groups = Filmography.groups(Filmography.entries(for: department, cast: cast, crew: crew))
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(groups) { group in
                        Text(group.title)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .padding(.top, 14)
                            .padding(.bottom, 4)
                            .accessibilityAddTraits(.isHeader)
                        ForEach(group.entries) { entry in
                            FilmographyRow(entry: entry,
                                           isUpcoming: group.title == Filmography.upcomingTitle,
                                           hidesRole: department == "Acting" && entry.type == .tv && spoilers.hideCharacterNames,
                                           hidesEpisodes: spoilers.hideEpisodeCounts)
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func departmentPicker(selection: String) -> some View {
        let binding = Binding<String>(
            get: { selection },
            set: { selectedDepartment = $0 }
        )
        if departments.count <= 3 {
            Picker("Role", selection: binding) {
                ForEach(departments, id: \.self) { Text($0).tag($0) }
            }
            .pickerStyle(.segmented)
        } else {
            Picker("Role", selection: binding) {
                ForEach(departments, id: \.self) { Text($0).tag($0) }
            }
            .pickerStyle(.menu)
            .tint(.primary)
        }
    }
}

private struct FilmographyRow: View {
    let entry: FilmographyEntry
    let isUpcoming: Bool
    let hidesRole: Bool
    let hidesEpisodes: Bool
    @State private var isRevealed = false

    private var details: String? {
        let parts = [
            entry.role,
            MediaFormat.episodeCount(entry.episodeCount),
            isUpcoming ? DateUtils.formattedDate(entry.date) : nil,
        ].compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    /// Something in the details line is a spoiler; one tap reveals the whole line
    private var hasHiddenDetail: Bool {
        (hidesRole && entry.role != nil) || (hidesEpisodes && entry.episodeCount != nil)
    }

    var body: some View {
        NavigationLink(value: MediaDestination(id: entry.mediaID, type: entry.type, preview: entry.preview)) {
            HStack(spacing: 12) {
                CachedAsyncImage(url: TMDBConfig.imageURL(path: entry.posterPath, size: .w154)) { image in
                    image.resizable().aspectRatio(contentMode: .fill)
                } placeholder: {
                    Rectangle()
                        .fill(.quaternary)
                        .overlay {
                            Image(systemName: entry.type == .tv ? "tv" : "film")
                                .font(.caption)
                                .foregroundStyle(.tertiary)
                        }
                }
                .frame(width: 40, height: 60)
                .background(.quaternary)
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    Text(entry.title)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.primary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                    if let details {
                        SpoilerText(text: details, isHidden: hasHiddenDetail, label: "Role", revealed: $isRevealed)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.vertical, 6)
            .contentShape(Rectangle())
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(hasHiddenDetail && !isRevealed ? entry.title : [entry.title, details].compactMap { $0 }.joined(separator: ", "))
            .spoilerRevealAction(isHiding: hasHiddenDetail && !isRevealed, revealed: $isRevealed)
        }
        .buttonStyle(.plain)
        .titleContextMenu(id: entry.mediaID, type: entry.type, title: entry.title)
    }
}
