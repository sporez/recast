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
        if model.isPerson {
            ProfileImage(path: model.imagePath, name: model.title)
                .frame(width: 56, height: 56)
                .background(.quaternary)
                .clipShape(Circle())
                .frame(width: 56, height: 84)
        } else {
            PosterImage(path: model.imagePath, title: model.title, type: model.mediaType, size: .w185, style: .thumbnail)
                .frame(width: 56, height: 84)
                .background(.quaternary)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
    }
}
