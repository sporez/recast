import SwiftUI

struct SectionHeader: View {
    let title: String
    var isCompact: Bool = false

    var body: some View {
        HStack {
            Text(title)
                .font(isCompact ? .headline.weight(.bold) : .title3.weight(.bold))
                .foregroundStyle(.primary)
            Spacer()
            Image(systemName: "chevron.right")
                .font(.caption.weight(.bold))
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal)
        .padding(.top, isCompact ? 4 : 8)
    }
}
