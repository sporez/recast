import SwiftUI

struct CastRowView: View {
    let cast: [CastMember]
    var settings: SpoilerSettings = SpoilerSettings()
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Cast")
                .font(.headline)
                .padding(.horizontal)
            
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: 16) {
                    ForEach(cast) { member in
                        NavigationLink(value: MediaDestination.person(member.id)) {
                            VStack {
                                AsyncImage(url: TMDBConfig.imageURL(path: member.profilePath, size: .w185)) { phase in
                                    if let image = phase.image {
                                        image
                                            .resizable()
                                            .aspectRatio(contentMode: .fill)
                                    } else {
                                        Circle()
                                            .fill(Color(uiColor: .systemGray5))
                                            .overlay(Image(systemName: "person.fill").foregroundStyle(.secondary))
                                    }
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
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }
                .padding(.horizontal)
            }
        }
    }
}
