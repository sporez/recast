import SwiftUI
import UIKit

extension View {
    /// Hides the keyboard when the user taps anywhere that isn't a text field, or scrolls, on every
    /// screen and sheet in the window. Apply once, at the root.
    ///
    /// UIKit because SwiftUI can't observe taps app-wide or resign focus it doesn't own (approved by
    /// Neil, 2026-11-22). The recognizer doesn't cancel or delay touches, so buttons, rows and
    /// gestures underneath still work.
    func dismissesKeyboardOnTap() -> some View {
        background {
            KeyboardDismissInstaller()
                .frame(width: 0, height: 0)
                .accessibilityHidden(true)
        }
        .scrollDismissesKeyboard(.interactively)
    }
}

/// Zero-size view whose only job is to reach the window and install the recognizer.
private struct KeyboardDismissInstaller: UIViewRepresentable {
    func makeUIView(context: Context) -> InstallerView { InstallerView() }
    func updateUIView(_ uiView: InstallerView, context: Context) {}

    final class InstallerView: UIView {
        override func didMoveToWindow() {
            super.didMoveToWindow()
            if let window { KeyboardDismissRecognizer.install(on: window) }
        }
    }
}

/// Window-level tap that ends editing. Sheets and alerts are presented in the same window, so it
/// covers them too.
private final class KeyboardDismissRecognizer: UITapGestureRecognizer, UIGestureRecognizerDelegate {
    static func install(on window: UIWindow) {
        guard !(window.gestureRecognizers ?? []).contains(where: { $0 is KeyboardDismissRecognizer }) else { return }
        let recognizer = KeyboardDismissRecognizer(target: nil, action: nil)
        recognizer.addTarget(recognizer, action: #selector(endEditing))
        recognizer.cancelsTouchesInView = false
        recognizer.delaysTouchesBegan = false
        recognizer.delaysTouchesEnded = false
        recognizer.delegate = recognizer
        window.addGestureRecognizer(recognizer)
    }

    @objc private func endEditing() {
        view?.endEditing(true)
    }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
                           shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool {
        true
    }

    /// Taps on a text field (or its clear button) move focus rather than dismissing the keyboard.
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        var view = touch.view
        while let current = view {
            if current is UITextInput { return false }
            view = current.superview
        }
        return true
    }
}
