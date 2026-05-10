import Foundation

enum InsertionStrategy: String, Codable {
    case strictPaste
    case appLevelPaste
    case copyOnly
    case manualCopy
}

enum ClipboardRestoreStatus: String, Codable {
    case notAttempted
    case restored
    case skippedChanged
}

struct InsertionResult {
    let strategy: InsertionStrategy
    let message: String
    let currentSnapshot: FocusSnapshot?
    let didPostPaste: Bool
    let clipboardRestoreStatus: ClipboardRestoreStatus
    let secureFieldBlocked: Bool

    static func blocked(
        strategy: InsertionStrategy,
        message: String,
        currentSnapshot: FocusSnapshot? = nil,
        secureFieldBlocked: Bool = false
    ) -> InsertionResult {
        InsertionResult(
            strategy: strategy,
            message: message,
            currentSnapshot: currentSnapshot,
            didPostPaste: false,
            clipboardRestoreStatus: .notAttempted,
            secureFieldBlocked: secureFieldBlocked
        )
    }
}
