import AppKit
import Foundation

@MainActor
final class SpikeViewModel: ObservableObject {
    @Published var accessibilityTrusted: Bool = AccessibilityPermissionService.isTrusted
    @Published var capturedSnapshot: FocusSnapshot?
    @Published var logEntries: [LogEntry] = [
        LogEntry("Ready. Grant Accessibility, then capture a target.")
    ]
    @Published var testText: String = "VoiceBrief insertion spike: paste fallback test."
    @Published var isCapturing: Bool = false
    @Published var captureCountdown: Int = 3
    @Published var privateModeEnabled: Bool = false
    @Published var lastEvalRecord: InsertionEvalRecord?
    @Published var manualASRInput: String = "VoiceBrief manual ASR transcript preview."
    @Published var transcriptPreview: String = ""
    @Published var selectedASRProfile: ASRModelProfile = .balancedLocal
    @Published var asrStatus: String = "Manual ASR runtime ready."

    private let focusCaptureService = FocusCaptureService()
    private let insertionService = PasteInsertionService()
    private let asrRuntime = ASRManualTranscriptionRuntime()

    var targetPolicy: TargetInsertionPolicy {
        TargetInsertionPolicyService.policy(for: capturedSnapshot, privateModeEnabled: privateModeEnabled)
    }

    func refreshAccessibilityStatus() {
        accessibilityTrusted = AccessibilityPermissionService.isTrusted
        appendLog(accessibilityTrusted ? "Accessibility permission is granted." : "Accessibility permission is not granted.")
    }

    func requestAccessibilityPermission() {
        _ = AccessibilityPermissionService.requestPrompt()
        appendLog("Requested Accessibility permission. If you grant it in System Settings, refresh or restart this app.")
        refreshAccessibilityStatus()
    }

    func transcribeManualASRInput() {
        let request = ASRTranscriptionRequest(
            input: .manualText(manualASRInput),
            modelProfile: selectedASRProfile,
            localeIdentifier: nil
        )

        Task { @MainActor in
            do {
                let result = try await asrRuntime.transcribe(request)
                transcriptPreview = result.text
                asrStatus = "Transcript ready via \(result.runtimeIdentifier) / \(result.modelProfile.displayName)."
                appendLog("Manual ASR produced transcript preview (\(result.text.count) chars).")
            } catch {
                asrStatus = error.localizedDescription
                appendLog("Manual ASR failed: \(error.localizedDescription)")
            }
        }
    }

    func useTranscriptPreviewAsFallbackText() {
        let trimmed = transcriptPreview.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            appendLog("Transcript preview is empty; fallback text unchanged.")
            return
        }

        testText = trimmed
        appendLog("Copied transcript preview into fallback text.")
    }

    func approveTranscriptPreviewAndRecommendedPaste() {
        let trimmed = transcriptPreview.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            appendLog("Approve + paste skipped: transcript preview is empty.")
            return
        }

        testText = trimmed
        appendLog("Approved transcript preview as insertion text.")
        recommendedPaste()
    }

    func captureTargetAfterDelay() {
        guard !isCapturing else { return }

        isCapturing = true
        captureCountdown = 3
        appendLog("Capture armed. The app will hide; focus the target text field.")

        Task { @MainActor in
            NSApp.hide(nil)

            for seconds in stride(from: 3, through: 1, by: -1) {
                captureCountdown = seconds
                try? await Task.sleep(nanoseconds: 1_000_000_000)
            }

            let snapshot = focusCaptureService.captureFrontmostTarget()
            capturedSnapshot = snapshot
            accessibilityTrusted = AccessibilityPermissionService.isTrusted
            isCapturing = false

            NSApp.activate()

            if let element = snapshot.focusedElement {
                appendLog("Captured \(snapshot.appName) [pid \(snapshot.processIdentifier)] with AX role \(element.role ?? "unknown").")
            } else if let error = snapshot.axErrorMessage {
                appendLog("Captured \(snapshot.appName), but AX element was unavailable: \(error)")
            } else {
                appendLog("Captured \(snapshot.appName), but no focused AX element was reported.")
            }
        }
    }

    func copyFallback() {
        PasteboardWriter.copy(text: testText)
        appendLog("Copied fallback text to the clipboard. This intentionally replaces the current clipboard.")
        recordCopyEval(strategy: .manualCopy, summary: "Manual Copy Fallback copied text to clipboard.")
    }

    func recommendedPaste() {
        let policy = targetPolicy

        switch policy.kind {
        case .strict:
            appendLog("Recommended route: Strict Paste. \(policy.reason)")
            pasteFallback()
        case .appLevelAllowed:
            var message = "Recommended route: App-Level Paste. \(policy.reason)"
            if let warning = policy.warning {
                message += " Warning: \(warning)"
            }
            appendLog(message)
            pasteAppLevelFallback()
        case .copyOnly:
            PasteboardWriter.copy(text: testText)
            var message = "Recommended route: Copy Only. \(policy.reason) Copied fallback text to the clipboard."
            if let warning = policy.warning {
                message += " Warning: \(warning)"
            }
            appendLog(message)
            recordCopyEval(strategy: .copyOnly, summary: message)
        }
    }

    func pasteFallback() {
        guard let snapshot = capturedSnapshot else {
            appendLog("Paste fallback skipped: capture a target first.")
            return
        }

        Task { @MainActor in
            let result = await insertionService.paste(text: testText, into: snapshot)
            if let currentSnapshot = result.currentSnapshot {
                appendLog("Revalidated target: \(currentSnapshot.appName) [pid \(currentSnapshot.processIdentifier)], role \(currentSnapshot.focusedElement?.role ?? "unknown").")
            }
            appendLog(result.message)
            recordEval(snapshot: snapshot, policy: TargetInsertionPolicyService.policy(for: snapshot, privateModeEnabled: privateModeEnabled), result: result)
            refreshAccessibilityStatus()
        }
    }

    func pasteAppLevelFallback() {
        guard let snapshot = capturedSnapshot else {
            appendLog("App-level paste skipped: capture a target first.")
            return
        }

        guard targetPolicy.allowsAppLevelPaste else {
            appendLog("App-level paste skipped by target policy: \(targetPolicy.reason)")
            return
        }

        Task { @MainActor in
            let result = await insertionService.pasteAppLevel(text: testText, into: snapshot)
            if let currentSnapshot = result.currentSnapshot {
                appendLog("App-level current target: \(currentSnapshot.appName) [pid \(currentSnapshot.processIdentifier)], role \(currentSnapshot.focusedElement?.role ?? "unknown").")
            }
            appendLog(result.message)
            recordEval(snapshot: snapshot, policy: TargetInsertionPolicyService.policy(for: snapshot, privateModeEnabled: privateModeEnabled), result: result)
            refreshAccessibilityStatus()
        }
    }

    func copyLastEvalMarkdown() {
        guard let lastEvalRecord else {
            appendLog("Eval export skipped: no eval record is available yet.")
            return
        }

        PasteboardWriter.copy(text: lastEvalRecord.markdownExportString)
        appendLog("Copied latest eval record as Markdown.")
    }

    func copyLastEvalJSON() {
        guard let lastEvalRecord else {
            appendLog("Eval export skipped: no eval record is available yet.")
            return
        }

        PasteboardWriter.copy(text: lastEvalRecord.jsonExportString)
        appendLog("Copied latest eval record as JSON.")
    }

    func copyLog() {
        PasteboardWriter.copy(text: formattedLog)
        appendLog("Copied run log to the clipboard.")
    }

    func copyCapturedSnapshot() {
        guard let capturedSnapshot else {
            appendLog("Snapshot copy skipped: capture a target first.")
            return
        }

        PasteboardWriter.copy(text: capturedSnapshot.markdownSummary)
        appendLog("Copied captured target snapshot as Markdown.")
    }

    private func appendLog(_ message: String) {
        logEntries.insert(LogEntry(message), at: 0)
    }

    private func recordEval(snapshot: FocusSnapshot, policy: TargetInsertionPolicy, result: InsertionResult) {
        lastEvalRecord = InsertionEvalRecord(
            snapshot: snapshot,
            policy: policy,
            insertionResult: result
        )
    }

    private func recordCopyEval(strategy: InsertionEvalStrategy, summary: String) {
        guard let capturedSnapshot else {
            return
        }

        lastEvalRecord = InsertionEvalRecord(
            snapshot: capturedSnapshot,
            policy: targetPolicy,
            strategyUsed: strategy,
            resultSummary: summary,
            clipboardRestored: .unknown,
            secureFieldBlocked: .known(false)
        )
    }

    private var formattedLog: String {
        logEntries
            .reversed()
            .map { entry in
                "- \(entry.timestamp.formatted(date: .numeric, time: .standard)): \(entry.message)"
            }
            .joined(separator: "\n")
    }
}

struct LogEntry: Identifiable {
    let id = UUID()
    let timestamp = Date()
    let message: String

    init(_ message: String) {
        self.message = message
    }
}
