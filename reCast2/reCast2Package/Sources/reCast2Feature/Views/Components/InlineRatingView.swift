import SwiftUI

struct InlineRatingView: View {
    let rating: Double?
    let onRate: (Double) -> Void
    let onDelete: () -> Void
    let onLoginRequired: () -> Void
    
    private var selectedStars: Int {
        guard let rating = rating else { return 0 }
        return Int(round(rating / 2.0))
    }
    
    var body: some View {
        HStack(spacing: 4) {
            ForEach(1...5, id: \.self) { index in
                Image(systemName: index <= selectedStars ? "star.fill" : "star")
                    .font(.system(size: 20))
                    .foregroundStyle(index <= selectedStars ? .yellow : .gray.opacity(0.5))
                    .onTapGesture {
                        if !AuthManager.shared.isAuthenticated {
                            onLoginRequired()
                            return
                        }
                        
                        if index == selectedStars {
                            onDelete()
                        } else {
                            onRate(Double(index * 2))
                        }
                    }
            }
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
        .background(Color.secondary.opacity(0.1))
        .clipShape(Capsule())
    }
}
