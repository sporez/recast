import SwiftUI

/// Text the spoiler settings can hide. Tapping reveals just this text until you leave the
/// screen; VoiceOver hears "hidden to avoid spoilers" and can double-tap to reveal.
struct SpoilerText: View {
    let text: String
    let isHidden: Bool
    /// What the text is, for VoiceOver: "Episode title", "Character", "Summary"
    let label: String
    @State private var isRevealed = false

    var body: some View {
        let hides = isHidden && !isRevealed
        Text(text)
            .redacted(reason: hides ? .placeholder : [])
            .contentShape(Rectangle())
            .onTapGesture {
                if hides {
                    withAnimation(.easeInOut(duration: 0.2)) { isRevealed = true }
                }
            }
            .accessibilityLabel(hides ? "\(label) hidden to avoid spoilers" : text)
            .accessibilityAddTraits(hides ? .isButton : [])
            .accessibilityHint(hides ? "Double-tap to reveal" : "")
            .accessibilityAction {
                if hides { isRevealed = true }
            }
    }
}
