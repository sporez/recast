import SwiftUI

struct CastRowView: View {
    let cast: [CastMember]
    var settings: SpoilerSettings = SpoilerSettings()
    /// The title these credits belong to, passed on so the person page can say "In … as …"
    var source: CreditSource?
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Cast")
                .font(.headline)
                .padding(.horizontal)
                .accessibilityAddTraits(.isHeader)
            
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: 16) {
                    ForEach(cast) { member in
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
                                    .lineLimit(1)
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
