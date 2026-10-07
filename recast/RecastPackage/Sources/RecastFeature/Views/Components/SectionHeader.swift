import SwiftUI

struct SectionHeader: View {
    let title: String
    var isCompact: Bool = false
    /// Only headers that open a full list show the chevron
    var showsChevron: Bool = true

    var body: some View {
        HStack {
            Text(title)
                .font(isCompact ? .headline.weight(.bold) : .title3.weight(.bold))
                .foregroundStyle(.primary)
            Spacer()
            if showsChevron {
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
        .padding(.horizontal)
        .padding(.top, isCompact ? 4 : 8)
    }
}
