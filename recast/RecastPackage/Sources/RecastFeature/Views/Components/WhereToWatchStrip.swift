import SwiftUI

/// Inline "Stream on [logos] · Rent or buy on [logos]" row on title pages. Tapping opens the
/// full Where to Watch sheet.
struct WhereToWatchStrip: View {
    let summary: WatchSummary
    let region: String
    let onOpen: () -> Void

    private var regionName: String {
        Locale.current.localizedString(forRegionCode: region) ?? region
    }

    var body: some View {
        Button(action: onOpen) {
            HStack(spacing: 12) {
                if summary.isEmpty {
                    Label("Not streaming in \(regionName)", systemImage: "tv.slash")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                } else {
                    if !summary.stream.isEmpty {
                        group(title: "Stream on", providers: summary.stream)
                    }
                    if !summary.rentOrBuy.isEmpty {
                        group(title: summary.stream.isEmpty ? "Rent or buy on" : "Rent or buy", providers: summary.rentOrBuy)
                    }
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
            .background(.quaternary.opacity(0.6), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityText)
        .accessibilityHint("Shows every way to watch")
    }

    private func group(title: String, providers: [WatchProvider]) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            HStack(spacing: 6) {
                ForEach(providers.prefix(4)) { provider in
                    CachedAsyncImage(url: TMDBConfig.imageURL(path: provider.logoPath, size: .w92)) { image in
                        image.resizable().aspectRatio(contentMode: .fit)
                    } placeholder: {
                        RoundedRectangle(cornerRadius: 7).fill(.quaternary)
                    }
                    .frame(width: 30, height: 30)
                    .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                }
                if providers.count > 4 {
                    Text("+\(providers.count - 4)")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var accessibilityText: String {
        if summary.isEmpty { return "Not streaming in \(regionName)" }
        var parts: [String] = []
        if !summary.stream.isEmpty {
            parts.append("Stream on " + summary.stream.map(\.providerName).joined(separator: ", "))
        }
        if !summary.rentOrBuy.isEmpty {
            parts.append("Rent or buy on " + summary.rentOrBuy.map(\.providerName).joined(separator: ", "))
        }
        return parts.joined(separator: ". ")
    }
}
