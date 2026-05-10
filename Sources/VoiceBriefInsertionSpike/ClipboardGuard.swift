import AppKit
import Foundation

struct ClipboardGuard {
    private let snapshot: PasteboardSnapshot
    private let pasteboard: NSPasteboard
    private var injectedChangeCount: Int?

    init(pasteboard: NSPasteboard = .general) {
        self.pasteboard = pasteboard
        self.snapshot = PasteboardSnapshot.capture(from: pasteboard)
    }

    mutating func injectTemporaryString(_ text: String) {
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
        injectedChangeCount = pasteboard.changeCount
    }

    func restoreIfUnchanged() -> ClipboardRestoreStatus {
        guard let injectedChangeCount else {
            return .notAttempted
        }

        guard pasteboard.changeCount == injectedChangeCount else {
            return .skippedChanged
        }

        snapshot.restore(to: pasteboard)
        return .restored
    }
}
