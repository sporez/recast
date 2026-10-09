import SwiftUI

/// Poster grids: three columns on iPhone, as many as fit on iPad and in wide windows.
enum PosterGrid {
    nonisolated static func minimumWidth(for sizeClass: UserInterfaceSizeClass?) -> CGFloat {
        sizeClass == .regular ? 150 : 100
    }

    static func columns(for sizeClass: UserInterfaceSizeClass?) -> [GridItem] {
        [GridItem(.adaptive(minimum: minimumWidth(for: sizeClass)), spacing: 16)]
    }
}

extension View {
    /// Caps text-heavy content at a comfortable reading width and centres it on wide
    /// screens (iPad, landscape). No effect on iPhone in portrait.
    func readableWidth(alignment: Alignment = .leading) -> some View {
        frame(maxWidth: 720, alignment: alignment)
            .frame(maxWidth: .infinity)
    }
}
