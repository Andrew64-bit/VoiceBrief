import AppKit
import ApplicationServices
import Foundation

enum PasteboardWriter {
    static func copy(text: String) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
    }
}

@MainActor
struct PasteInsertionService {
    private let focusRevalidator = FocusRevalidator()

    func paste(text: String, into snapshot: FocusSnapshot) async -> InsertionResult {
        guard AccessibilityPermissionService.isTrusted else {
            return .blocked(
                strategy: .strictPaste,
                message: "Paste fallback blocked: Accessibility permission is required to reactivate the target and post Cmd+V.",
                currentSnapshot: nil
            )
        }

        if snapshot.focusedElement?.isLikelySecureField == true {
            return .blocked(
                strategy: .strictPaste,
                message: "Paste fallback blocked: captured AX element looks secure or password-related.",
                currentSnapshot: nil,
                secureFieldBlocked: true
            )
        }

        guard let app = runningApplication(pid: snapshot.processIdentifier) else {
            return .blocked(
                strategy: .strictPaste,
                message: "Paste fallback failed: captured app is no longer running.",
                currentSnapshot: nil
            )
        }

        app.activate(options: [])
        try? await Task.sleep(nanoseconds: 350_000_000)

        guard NSWorkspace.shared.frontmostApplication?.processIdentifier == snapshot.processIdentifier else {
            return .blocked(
                strategy: .strictPaste,
                message: "Paste fallback blocked: captured app \(snapshot.appName) could not be reactivated; no clipboard injection was performed.",
                currentSnapshot: nil
            )
        }

        let revalidation = focusRevalidator.revalidate(original: snapshot)
        guard revalidation.isValid else {
            NSApp.activate()
            return .blocked(
                strategy: .strictPaste,
                message: "Paste fallback blocked during revalidation: \(revalidation.failureReason ?? "unknown failure"). No clipboard injection was performed.",
                currentSnapshot: revalidation.currentSnapshot,
                secureFieldBlocked: revalidation.currentSnapshot.focusedElement?.isLikelySecureField == true
            )
        }

        var clipboardGuard = ClipboardGuard()
        clipboardGuard.injectTemporaryString(text)

        postCommandV()
        try? await Task.sleep(nanoseconds: 300_000_000)

        let restoreStatus = clipboardGuard.restoreIfUnchanged()

        NSApp.activate()

        if restoreStatus == .restored {
            return InsertionResult(
                strategy: .strictPaste,
                message: "Paste fallback posted Cmd+V into \(snapshot.appName) after target revalidation and restored the previous clipboard.",
                currentSnapshot: revalidation.currentSnapshot,
                didPostPaste: true,
                clipboardRestoreStatus: restoreStatus,
                secureFieldBlocked: false
            )
        } else {
            return InsertionResult(
                strategy: .strictPaste,
                message: "Paste fallback posted Cmd+V into \(snapshot.appName) after target revalidation, but clipboard restore was skipped because the clipboard changed.",
                currentSnapshot: revalidation.currentSnapshot,
                didPostPaste: true,
                clipboardRestoreStatus: restoreStatus,
                secureFieldBlocked: false
            )
        }
    }

    func pasteAppLevel(text: String, into snapshot: FocusSnapshot) async -> InsertionResult {
        guard AccessibilityPermissionService.isTrusted else {
            return .blocked(
                strategy: .appLevelPaste,
                message: "App-level paste blocked: Accessibility permission is required to reactivate the target and post Cmd+V.",
                currentSnapshot: nil
            )
        }

        if snapshot.focusedElement?.isLikelySecureField == true {
            return .blocked(
                strategy: .appLevelPaste,
                message: "App-level paste blocked: captured AX element looks secure or password-related.",
                currentSnapshot: nil,
                secureFieldBlocked: true
            )
        }

        guard let app = runningApplication(pid: snapshot.processIdentifier) else {
            return .blocked(
                strategy: .appLevelPaste,
                message: "App-level paste failed: captured app is no longer running.",
                currentSnapshot: nil
            )
        }

        app.activate(options: [])
        try? await Task.sleep(nanoseconds: 350_000_000)

        guard NSWorkspace.shared.frontmostApplication?.processIdentifier == snapshot.processIdentifier else {
            return .blocked(
                strategy: .appLevelPaste,
                message: "App-level paste blocked: captured app \(snapshot.appName) could not be reactivated; no clipboard injection was performed.",
                currentSnapshot: nil
            )
        }

        let currentSnapshot = FocusCaptureService().captureFrontmostTarget()
        guard currentSnapshot.processIdentifier == snapshot.processIdentifier else {
            NSApp.activate()
            return .blocked(
                strategy: .appLevelPaste,
                message: "App-level paste blocked: current pid \(currentSnapshot.processIdentifier) does not match captured pid \(snapshot.processIdentifier).",
                currentSnapshot: currentSnapshot
            )
        }

        if currentSnapshot.focusedElement?.isLikelySecureField == true {
            NSApp.activate()
            return .blocked(
                strategy: .appLevelPaste,
                message: "App-level paste blocked: current focused element looks secure or password-related.",
                currentSnapshot: currentSnapshot,
                secureFieldBlocked: true
            )
        }

        var clipboardGuard = ClipboardGuard()
        clipboardGuard.injectTemporaryString(text)

        postCommandV()
        try? await Task.sleep(nanoseconds: 300_000_000)

        let restoreStatus = clipboardGuard.restoreIfUnchanged()

        NSApp.activate()

        let axNote: String
        if currentSnapshot.focusedElement == nil {
            axNote = " AX focused element was unavailable, so this was not secure-field-safe."
        } else {
            axNote = " AX focused element was available and not flagged secure."
        }

        if restoreStatus == .restored {
            return InsertionResult(
                strategy: .appLevelPaste,
                message: "App-level paste posted Cmd+V into \(snapshot.appName) and restored the previous clipboard.\(axNote)",
                currentSnapshot: currentSnapshot,
                didPostPaste: true,
                clipboardRestoreStatus: restoreStatus,
                secureFieldBlocked: false
            )
        } else {
            return InsertionResult(
                strategy: .appLevelPaste,
                message: "App-level paste posted Cmd+V into \(snapshot.appName), but clipboard restore was skipped because the clipboard changed.\(axNote)",
                currentSnapshot: currentSnapshot,
                didPostPaste: true,
                clipboardRestoreStatus: restoreStatus,
                secureFieldBlocked: false
            )
        }
    }

    private func runningApplication(pid: pid_t) -> NSRunningApplication? {
        NSWorkspace.shared.runningApplications.first { app in
            app.processIdentifier == pid
        }
    }

    private func postCommandV() {
        let source = CGEventSource(stateID: .combinedSessionState)
        let virtualKeyV: CGKeyCode = 0x09

        let keyDown = CGEvent(keyboardEventSource: source, virtualKey: virtualKeyV, keyDown: true)
        keyDown?.flags = .maskCommand
        keyDown?.post(tap: .cghidEventTap)

        let keyUp = CGEvent(keyboardEventSource: source, virtualKey: virtualKeyV, keyDown: false)
        keyUp?.flags = .maskCommand
        keyUp?.post(tap: .cghidEventTap)
    }
}

struct PasteboardSnapshot {
    private let items: [[NSPasteboard.PasteboardType: Data]]

    static func capture(from pasteboard: NSPasteboard = .general) -> PasteboardSnapshot {
        let items: [[NSPasteboard.PasteboardType: Data]]

        if let pasteboardItems = pasteboard.pasteboardItems {
            items = pasteboardItems.map { item in
                var capturedItem: [NSPasteboard.PasteboardType: Data] = [:]

                for type in item.types {
                    if let data = item.data(forType: type) {
                        capturedItem[type] = data
                    }
                }

                return capturedItem
            }
        } else {
            items = []
        }

        return PasteboardSnapshot(items: items)
    }

    func restore(to pasteboard: NSPasteboard = .general) {
        pasteboard.clearContents()

        let restoredItems = items.map { capturedItem in
            let pasteboardItem = NSPasteboardItem()

            for (type, data) in capturedItem {
                pasteboardItem.setData(data, forType: type)
            }

            return pasteboardItem
        }

        pasteboard.writeObjects(restoredItems)
    }
}
