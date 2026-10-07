import SwiftUI

struct CastRowView: View {
    let cast: [CastMember]
    var settings: SpoilerSettings = SpoilerSettings()
    /// The title these credits belong to, passed on so the person page can say "In … as …"
    var source: CreditSource?

    /// Top-billed names shown in the row; everyone is on the Cast & Crew screen
    static let rowLimit = 15

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Cast")
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                if let source {
                    NavigationLink(value: CastCrewDestination(source: source)) {
                        HStack(spacing: 4) {
                            Text("Cast & Crew")
                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.bold))
                        }
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal)

            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(alignment: .top, spacing: 16) {
                    ForEach(cast.prefix(Self.rowLimit)) { member in
                        NavigationLink(value: MediaDestination.person(
                            member.id, context: source?.context(role: member.displayRole, episodeCount: member.episodeCount))) {
                            VStack {
                                CachedAsyncImage(url: TMDBConfig.imageURL(path: member.profilePath, size: .w185)) { image in
                                    image
                                        .resizable()
                                        .aspectRatio(contentMode: .fill)
                                } placeholder: {
                                    Circle()
                                        .fill(Color(uiColor: .systemGray5))
                                        .overlay(Image(systemName: "person.fill").foregroundStyle(.secondary))
                                }
                                .frame(width: 80, height: 80)
                                .clipShape(Circle())
                                .shadow(radius: 2)
                                
                                Text(member.name)
                                    .font(.caption.weight(.medium))
                                    .lineLimit(2)
                                    .multilineTextAlignment(.center)
                                    .foregroundStyle(.primary)
                                
                                if settings.hideCharacterNames {
                                    Text("xxxxxxxx")
                                        .font(.caption2)
                                        .redacted(reason: .placeholder)
                                        .lineLimit(1)
                                } else {
                                    Text(member.displayRole)
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                }
                                
                                if member.episodeCount > 0 {
                                    if settings.hideEpisodeCounts {
                                        Text("xxxxx")
                                            .font(.caption2)
                                            .redacted(reason: .placeholder)
                                            .lineLimit(1)
                                    } else {
                                        Text("\(member.episodeCount) eps")
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                            .lineLimit(1)
                                    }
                                }
                            }
                            .frame(width: 90)
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel(accessibilityLabel(for: member))
                        }
                        .buttonStyle(PlainButtonStyle())
                        .accessibilityIdentifier("cast.member")
                    }
                    if let source, cast.count > Self.rowLimit {
                        NavigationLink(value: CastCrewDestination(source: source)) {
                            VStack(spacing: 8) {
                                Circle()
                                    .fill(.quaternary)
                                    .frame(width: 80, height: 80)
                                    .overlay {
                                        Image(systemName: "person.2.fill")
                                            .font(.title2)
                                            .foregroundStyle(.secondary)
                                    }
                                Text("See All")
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(.primary)
                                Text("\(cast.count) people")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                            .frame(width: 90)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("See all \(cast.count) cast members")
                    }
                }
                .padding(.horizontal)
            }
        }
    }

    /// Leaves out details hidden by spoiler settings so VoiceOver doesn't read them either
    private func accessibilityLabel(for member: CastMember) -> String {
        var parts = [member.name]
        if !settings.hideCharacterNames, !member.displayRole.isEmpty {
            parts.append("as \(member.displayRole)")
        }
        if member.episodeCount > 0, !settings.hideEpisodeCounts {
            parts.append("\(member.episodeCount) episodes")
        }
        return parts.joined(separator: ", ")
    }
}
