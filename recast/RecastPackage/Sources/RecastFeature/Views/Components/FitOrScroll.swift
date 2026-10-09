import SwiftUI

/// Shows content as is when it fits, and in a scroll view when large text sizes make it
/// taller than the screen (e.g. an empty or error state's buttons would be cut off).
struct FitOrScroll<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        ViewThatFits(in: .vertical) {
            content
            ScrollView {
                content
            }
        }
    }
}
