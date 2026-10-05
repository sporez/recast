import SwiftUI

struct InlineRatingView: View {
    let rating: Double?
    let onRate: (Double) -> Void
    let onDelete: () -> Void
    let onLoginRequired: () -> Void

    @ScaledMetric(relativeTo: .title3) private var starSize: CGFloat = 20
    
    private var selectedStars: Int {
        guard let rating = rating else { return 0 }
        return Int(round(rating / 2.0))
    }
    
    var body: some View {
        HStack(spacing: 4) {
            ForEach(1...5, id: \.self) { index in
                Image(systemName: index <= selectedStars ? "star.fill" : "star")
                    .font(.system(size: starSize))
                    .foregroundStyle(index <= selectedStars ? .yellow : .gray.opacity(0.5))
                    .padding(2)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        select(index)
                    }
            }
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
        .background(Color.secondary.opacity(0.1))
        .clipShape(Capsule())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Your rating")
        .accessibilityValue(selectedStars == 0 ? "Not rated" : "\(selectedStars) of 5 stars")
        .accessibilityHint(AuthManager.shared.isAuthenticated ? "Swipe up or down to change your rating" : "Sign in to rate")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment:
                select(min(selectedStars + 1, 5), toggling: false)
            case .decrement:
                if selectedStars == 1 {
                    onDelete()
                } else if selectedStars > 1 {
                    select(selectedStars - 1, toggling: false)
                }
            @unknown default:
                break
            }
        }
    }

    /// Tapping the current star again clears the rating.
    private func select(_ stars: Int, toggling: Bool = true) {
        guard AuthManager.shared.isAuthenticated else {
            onLoginRequired()
            return
        }
        if toggling && stars == selectedStars {
            onDelete()
        } else if stars != selectedStars {
            onRate(Double(stars * 2))
        }
    }
}
