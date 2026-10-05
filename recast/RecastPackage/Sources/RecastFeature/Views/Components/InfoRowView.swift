import SwiftUI

struct InfoRowView: View {
    let label: String
    let value: String
    @ScaledMetric(relativeTo: .subheadline) private var labelWidth: CGFloat = 100
    
    var body: some View {
        HStack {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .frame(width: labelWidth, alignment: .leading)
            
            Text(value)
                .font(.subheadline)
                .foregroundStyle(.primary)
        }
        .accessibilityElement(children: .combine)
    }
}
