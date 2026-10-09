import SwiftUI

/// The signed-in user's TMDB rating for a title. Tapping opens the Rate sheet; nothing is
/// changed or deleted by tapping the stars themselves.
struct YourRatingRow: View {
    let account: MediaAccountModel
    @State private var showRateSheet = false

    var body: some View {
        Button {
            showRateSheet = true
        } label: {
            HStack(spacing: 10) {
                StarsView(value: account.userRating ?? 0, size: 16)
                if let rating = account.userRating {
                    Text("Your rating \(RatingScale.text(rating))")
                        .font(.subheadline.weight(.medium))
                } else {
                    Text("Rate")
                        .font(.subheadline.weight(.medium))
                }
            }
            .foregroundStyle(.primary)
            .padding(.horizontal, 14)
            .frame(minHeight: 44)
            .background(Color.secondary.opacity(0.12), in: Capsule())
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .disabled(account.isPending(.rating))
        .accessibilityLabel(account.userRating.map { "Your rating, \(RatingScale.text($0)) out of 10" } ?? "Rate this title")
        .accessibilityHint("Opens the rating sheet")
        .sheet(isPresented: $showRateSheet) {
            RateSheet(account: account)
        }
    }
}

/// Five stars filled to a 0–10 rating (half points show as partial stars).
struct StarsView: View {
    let value: Double
    var size: CGFloat = 16

    var body: some View {
        HStack(spacing: 2) {
            ForEach(Array(RatingScale.starFills(value).enumerated()), id: \.offset) { _, fill in
                Image(systemName: "star.fill")
                    .font(.system(size: size))
                    .foregroundStyle(.gray.opacity(0.35))
                    .overlay(alignment: .leading) {
                        GeometryReader { proxy in
                            Image(systemName: "star.fill")
                                .font(.system(size: size))
                                .foregroundStyle(.orange) // Same star colour as cards; yellow fades on white
                                .frame(width: proxy.size.width * fill, alignment: .leading)
                                .clipped()
                        }
                    }
            }
        }
        .accessibilityHidden(true)
    }
}

/// Rate a title on TMDB's scale (0.5–10 in half points), or remove the rating.
struct RateSheet: View {
    let account: MediaAccountModel
    @State private var value: Double
    @Environment(\.dismiss) private var dismiss

    init(account: MediaAccountModel) {
        self.account = account
        _value = State(initialValue: account.userRating.map(RatingScale.normalized) ?? 7)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(RatingScale.text(value))
                        .font(.system(.largeTitle, design: .rounded).weight(.bold))
                        .contentTransition(.numericText())
                    Text("/ 10")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }
                StarsView(value: value, size: 30)
                Slider(value: $value, in: RatingScale.range, step: RatingScale.step) {
                    Text("Rating")
                } minimumValueLabel: {
                    Text(RatingScale.text(RatingScale.range.lowerBound)).font(.caption).foregroundStyle(.secondary)
                } maximumValueLabel: {
                    Text(RatingScale.text(RatingScale.range.upperBound)).font(.caption).foregroundStyle(.secondary)
                }
                .accessibilityValue("\(RatingScale.text(value)) out of 10")
            }
            .padding(.horizontal, 24)
            .padding(.top, 8)
            .frame(maxHeight: .infinity, alignment: .top)
            .navigationTitle("Rate")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                    }
                    .accessibilityLabel("Close")
                }
            }
            .safeAreaInset(edge: .bottom) {
                HStack(spacing: 12) {
                    if account.userRating != nil {
                        Button(role: .destructive) {
                            Task { await account.deleteRating() }
                            dismiss()
                        } label: {
                            Text("Remove Rating")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.glass)
                        .controlSize(.large)
                    }
                    Button {
                        let rating = RatingScale.normalized(value)
                        Task { await account.rate(value: rating) }
                        dismiss()
                    } label: {
                        Text("Save")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.glassProminent)
                    .controlSize(.large)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 8)
            }
        }
        .presentationDetents([.medium])
        .presentationDragIndicator(.visible)
    }
}
