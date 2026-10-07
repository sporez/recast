import SwiftUI

/// Recent searches on the empty Search screen; tapping one runs it again.
struct RecentSearchesSection: View {
    let searches: [String]
    let onSelect: (String) -> Void
    let onClear: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HistoryHeader(title: "Recent Searches", onClear: onClear)
            ForEach(searches.prefix(5), id: \.self) { query in
                Button {
                    onSelect(query)
                } label: {
                    Label(query, systemImage: "clock.arrow.circlepath")
                        .foregroundStyle(.primary)
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(.horizontal)
                .accessibilityHint("Searches again")
            }
        }
    }
}

/// Titles and people opened recently, newest first.
struct RecentlyViewedSection: View {
    let items: [RecentItem]
    let onClear: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HistoryHeader(title: "Recently Viewed", onClear: onClear)
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(alignment: .top, spacing: 14) {
                    ForEach(items) { item in
                        NavigationLink(value: item.destination) {
                            VStack(alignment: .leading, spacing: 6) {
                                artwork(for: item)
                                Text(item.title)
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(.primary)
                                    .lineLimit(2)
                                    .multilineTextAlignment(.leading)
                            }
                            .frame(width: 80, alignment: .leading)
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel(item.title)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal)
            }
        }
    }

    @ViewBuilder
    private func artwork(for item: RecentItem) -> some View {
        let image = CachedAsyncImage(url: TMDBConfig.imageURL(path: item.imagePath, size: .w185)) { image in
            image.resizable().aspectRatio(contentMode: .fill)
        } placeholder: {
            Rectangle()
                .fill(.quaternary)
                .overlay {
                    Image(systemName: item.kind == .person ? "person.fill" : item.kind == .tv ? "tv" : "film")
                        .foregroundStyle(.tertiary)
                }
        }
        if item.kind == .person {
            image
                .frame(width: 80, height: 80)
                .background(.quaternary)
                .clipShape(Circle())
        } else {
            image
                .frame(width: 80, height: 120)
                .background(.quaternary)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
    }
}

private struct HistoryHeader: View {
    let title: String
    let onClear: () -> Void

    var body: some View {
        HStack {
            Text(title)
                .font(.title3.weight(.bold))
                .accessibilityAddTraits(.isHeader)
            Spacer()
            Button("Clear", action: onClear)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .accessibilityLabel("Clear \(title)")
        }
        .padding(.horizontal)
    }
}
