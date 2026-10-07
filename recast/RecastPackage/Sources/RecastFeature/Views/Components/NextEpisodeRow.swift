import SwiftUI

/// "Next episode · S3 E5 · "Title" · Thu, Oct 16" on pages of shows still airing.
struct NextEpisodeRow: View {
    let info: EpisodeAiringInfo

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "calendar")
                .font(.title3)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(info.label)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(info.detail)
                    .font(.subheadline.weight(.medium))
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(.quaternary.opacity(0.6), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}
