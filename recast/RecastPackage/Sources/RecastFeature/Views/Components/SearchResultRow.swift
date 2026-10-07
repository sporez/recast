import SwiftUI

/// One search result: poster (or a round headshot for people), title, kind/year/score and a
/// line that tells similar results apart.
struct SearchResultRow: View {
    let model: SearchResultRowModel

    var body: some View {
        NavigationLink(value: model.destination) {
            HStack(alignment: .center, spacing: 14) {
                artwork
                VStack(alignment: .leading, spacing: 3) {
                    Text(model.title)
                        .font(.headline)
                        .foregroundStyle(.primary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                    Text(model.meta)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    if let detail = model.detail {
                        Text(detail)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.vertical, 8)
            .contentShape(Rectangle())
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(model.accessibilityLabel)
        }
        .buttonStyle(.plain)
        .titleContextMenu(id: model.mediaID, type: model.mediaType, title: model.title)
    }

    @ViewBuilder
    private var artwork: some View {
        let image = CachedAsyncImage(url: TMDBConfig.imageURL(path: model.imagePath, size: .w185)) { image in
            image.resizable().aspectRatio(contentMode: .fill)
        } placeholder: {
            Rectangle()
                .fill(.quaternary)
                .overlay {
                    Image(systemName: model.isPerson ? "person.fill" : model.mediaType == .tv ? "tv" : "film")
                        .foregroundStyle(.tertiary)
                }
        }
        if model.isPerson {
            image
                .frame(width: 56, height: 56)
                .background(.quaternary)
                .clipShape(Circle())
                .frame(width: 56, height: 84)
        } else {
            image
                .frame(width: 56, height: 84)
                .background(.quaternary)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
    }
}
