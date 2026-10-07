import SwiftUI

/// Text the spoiler settings can hide. Tapping reveals just this text until you leave the
/// screen; VoiceOver hears "hidden to avoid spoilers" and can double-tap to reveal.
struct SpoilerText: View {
    let text: String
    let isHidden: Bool
    /// What the text is, for VoiceOver: "Episode title", "Character", "Summary"
    let label: String
    /// Shared with the row when one reveal should show everything hidden in it
    var revealed: Binding<Bool>?
    @State private var localRevealed = false

    private var isRevealed: Bool {
        revealed?.wrappedValue ?? localRevealed
    }

    private func reveal() {
        if let revealed {
            revealed.wrappedValue = true
        } else {
            localRevealed = true
        }
    }

    var body: some View {
        let hides = isHidden && !isRevealed
        Text(text)
            .redacted(reason: hides ? .placeholder : [])
            .contentShape(Rectangle())
            .onTapGesture {
                if hides {
                    withAnimation(.easeInOut(duration: 0.2)) { reveal() }
                }
            }
            .accessibilityLabel(hides ? "\(label) hidden to avoid spoilers" : text)
            .accessibilityAddTraits(hides ? .isButton : [])
            .accessibilityHint(hides ? "Double-tap to reveal" : "")
            .accessibilityAction {
                if hides { reveal() }
            }
    }
}

extension View {
    /// Lets VoiceOver users reveal a row's spoiler-hidden details, which the row's combined
    /// label leaves out.
    func spoilerRevealAction(isHiding: Bool, revealed: Binding<Bool>) -> some View {
        accessibilityActions {
            if isHiding {
                Button("Reveal hidden details") { revealed.wrappedValue = true }
            }
        }
    }
}
