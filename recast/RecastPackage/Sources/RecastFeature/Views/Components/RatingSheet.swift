import SwiftUI

struct RatingSheet: View {
    let title: String
    let currentRating: Double?
    let onRate: (Double) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var selectedRating: Int = 0
    
    init(title: String, currentRating: Double?, onRate: @escaping (Double) -> Void) {
        self.title = title
        self.currentRating = currentRating
        self.onRate = onRate
        // Initialize state based on current rating (1-10 -> 1-5)
        if let current = currentRating {
            _selectedRating = State(initialValue: Int(round(current / 2.0)))
        }
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 30) {
                Text("Rate")
                    .font(.headline)
                    .foregroundStyle(.secondary)
                
                Text(title)
                    .font(.title2.bold())
                    .multilineTextAlignment(.center)
                
                HStack(spacing: 15) {
                    ForEach(1...5, id: \.self) { index in
                        Image(systemName: index <= selectedRating ? "star.fill" : "star")
                            .font(.system(size: 40))
                            .foregroundStyle(.yellow)
                            .onTapGesture {
                                selectedRating = index
                            }
                    }
                }
                .padding()
                
                Text(ratingDescription)
                    .font(.headline)
                    .foregroundStyle(.secondary)
                    .animation(.none, value: selectedRating)
                
                Button {
                    onRate(Double(selectedRating * 2))
                    dismiss()
                } label: {
                    Text("Submit")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.blue)
                        .foregroundColor(.white)
                        .cornerRadius(12)
                }
                .disabled(selectedRating == 0)
                .padding(.top)
                
                Spacer()
            }
            .padding()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.height(350)])
    }
    
    var ratingDescription: String {
        switch selectedRating {
        case 1: return "Poor"
        case 2: return "Fair"
        case 3: return "Good"
        case 4: return "Very Good"
        case 5: return "Excellent"
        default: return "Tap to Rate"
        }
    }
}
