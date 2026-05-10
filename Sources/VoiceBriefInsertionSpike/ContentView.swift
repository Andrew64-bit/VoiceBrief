import SwiftUI

struct ContentView: View {
    @ObservedObject var viewModel: SpikeViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            header
            permissionRow
            privacyRow
            captureRow
            asrSpikeView
            testTextEditor
            targetSummary
            evalExportView
            logView
        }
        .padding(24)
        .task {
            viewModel.refreshAccessibilityStatus()
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("VoiceBrief Insertion Spike")
                .font(.title2.weight(.semibold))
            Text("macOS focus capture, Accessibility metadata, and guarded copy/paste fallback. No ASR.")
                .foregroundStyle(.secondary)
        }
    }

    private var permissionRow: some View {
        HStack(spacing: 12) {
            Label(
                viewModel.accessibilityTrusted ? "Accessibility granted" : "Accessibility not granted",
                systemImage: viewModel.accessibilityTrusted ? "checkmark.circle.fill" : "exclamationmark.triangle.fill"
            )
            .foregroundStyle(viewModel.accessibilityTrusted ? .green : .orange)

            Spacer()

            Button("Refresh") {
                viewModel.refreshAccessibilityStatus()
            }

            Button("Request Accessibility") {
                viewModel.requestAccessibilityPermission()
            }
            .buttonStyle(.borderedProminent)
        }
    }

    private var privacyRow: some View {
        Toggle(isOn: $viewModel.privateModeEnabled) {
            Label("Private Mode", systemImage: viewModel.privateModeEnabled ? "lock.fill" : "lock.open")
        }
        .toggleStyle(.switch)
    }

    private var captureRow: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                Button {
                    viewModel.captureTargetAfterDelay()
                } label: {
                    Label("Capture Target in 3s", systemImage: "scope")
                }
                .disabled(viewModel.isCapturing)

                Button {
                    viewModel.recommendedPaste()
                } label: {
                    Label(viewModel.targetPolicy.recommendedActionLabel, systemImage: "arrow.down.doc.fill")
                }
                .buttonStyle(.borderedProminent)
                .disabled(viewModel.isCapturing)

                Button {
                    viewModel.copyFallback()
                } label: {
                    Label("Copy Fallback", systemImage: "doc.on.doc")
                }

                Button {
                    viewModel.pasteFallback()
                } label: {
                    Label("Strict Paste", systemImage: "checkmark.shield")
                }
                .disabled(viewModel.capturedSnapshot == nil || viewModel.isCapturing || !viewModel.targetPolicy.allowsStrictPaste)

                Button {
                    viewModel.pasteAppLevelFallback()
                } label: {
                    Label("App-Level Paste", systemImage: "exclamationmark.arrow.triangle.2.circlepath")
                }
                .disabled(viewModel.capturedSnapshot == nil || viewModel.isCapturing || !viewModel.targetPolicy.allowsAppLevelPaste)

                Spacer()
            }

            HStack(spacing: 12) {
                Button {
                    viewModel.copyCapturedSnapshot()
                } label: {
                    Label("Copy Snapshot", systemImage: "list.clipboard")
                }
                .disabled(viewModel.capturedSnapshot == nil)

                Button {
                    viewModel.copyLog()
                } label: {
                    Label("Copy Log", systemImage: "doc.plaintext")
                }

                Button {
                    viewModel.copyLastEvalMarkdown()
                } label: {
                    Label("Copy Eval MD", systemImage: "tablecells")
                }
                .disabled(viewModel.lastEvalRecord == nil)

                Button {
                    viewModel.copyLastEvalJSON()
                } label: {
                    Label("Copy Eval JSON", systemImage: "curlybraces")
                }
                .disabled(viewModel.lastEvalRecord == nil)

                Spacer()
            }

            if viewModel.isCapturing {
                Text("Focus the target app/text field now. Capturing in \(viewModel.captureCountdown)s...")
                    .foregroundStyle(.secondary)
            }
        }
    }

    @ViewBuilder
    private var evalExportView: some View {
        if let record = viewModel.lastEvalRecord {
            VStack(alignment: .leading, spacing: 8) {
                Text("Latest Eval Record")
                    .font(.headline)

                Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 6) {
                    GridRow {
                        Text("Strategy").foregroundStyle(.secondary)
                        Text(record.strategyUsed.label)
                    }
                    GridRow {
                        Text("Result").foregroundStyle(.secondary)
                        Text(record.resultSummary)
                    }
                    GridRow {
                        Text("Clipboard restored").foregroundStyle(.secondary)
                        Text(record.clipboardRestored.markdownValue)
                    }
                    GridRow {
                        Text("Secure blocked").foregroundStyle(.secondary)
                        Text(record.secureFieldBlocked.markdownValue)
                    }
                }
            }
        }
    }

    private var testTextEditor: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Fallback Text")
                .font(.headline)

            TextEditor(text: $viewModel.testText)
                .font(.body.monospaced())
                .frame(height: 94)
                .overlay {
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(Color.secondary.opacity(0.25))
                }
        }
    }

    private var asrSpikeView: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Manual ASR Spike")
                .font(.headline)

            HStack(spacing: 12) {
                Picker("Profile", selection: $viewModel.selectedASRProfile) {
                    ForEach(ASRModelProfile.allCases, id: \.self) { profile in
                        Text(profile.displayName).tag(profile)
                    }
                }
                .frame(width: 220)

                Button {
                    viewModel.transcribeManualASRInput()
                } label: {
                    Label("Transcribe Manual Text", systemImage: "waveform")
                }

                Button {
                    viewModel.useTranscriptPreviewAsFallbackText()
                } label: {
                    Label("Use Preview", systemImage: "arrow.down.to.line")
                }
                .disabled(viewModel.transcriptPreview.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                Button {
                    viewModel.approveTranscriptPreviewAndRecommendedPaste()
                } label: {
                    Label("Approve + Recommended", systemImage: "paperplane.fill")
                }
                .buttonStyle(.borderedProminent)
                .disabled(viewModel.transcriptPreview.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || viewModel.isCapturing)

                Spacer()
            }

            TextEditor(text: $viewModel.manualASRInput)
                .font(.body)
                .frame(height: 64)
                .overlay {
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(Color.secondary.opacity(0.25))
                }

            if !viewModel.transcriptPreview.isEmpty {
                Text(viewModel.transcriptPreview)
                    .textSelection(.enabled)
                    .padding(8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.secondary.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 6))
            }

            Text(viewModel.asrStatus)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var targetSummary: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Captured Target")
                .font(.headline)

            if let snapshot = viewModel.capturedSnapshot {
                Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 8) {
                    GridRow {
                        Text("App").foregroundStyle(.secondary)
                        Text(snapshot.appName)
                    }
                    GridRow {
                        Text("Bundle ID").foregroundStyle(.secondary)
                        Text(snapshot.bundleIdentifier ?? "unknown")
                            .font(.body.monospaced())
                    }
                    GridRow {
                        Text("PID").foregroundStyle(.secondary)
                        Text(String(snapshot.processIdentifier))
                            .font(.body.monospaced())
                    }
                    GridRow {
                        Text("Captured").foregroundStyle(.secondary)
                        Text(snapshot.capturedAt.formatted(date: .omitted, time: .standard))
                    }
                    GridRow {
                        Text("AX trusted").foregroundStyle(.secondary)
                        Text(snapshot.accessibilityTrusted ? "yes" : "no")
                    }
                    GridRow {
                        Text("Target policy").foregroundStyle(.secondary)
                        Text(viewModel.targetPolicy.kind.label)
                            .font(.body.weight(.medium))
                    }
                    GridRow {
                        Text("Policy reason").foregroundStyle(.secondary)
                        Text(viewModel.targetPolicy.reason)
                    }
                    if let warning = viewModel.targetPolicy.warning {
                        GridRow {
                            Text("Policy warning").foregroundStyle(.secondary)
                            Text(warning)
                                .foregroundStyle(.orange)
                        }
                    }

                    if let element = snapshot.focusedElement {
                        GridRow {
                            Text("AX role").foregroundStyle(.secondary)
                            Text(element.role ?? "unknown")
                                .font(.body.monospaced())
                        }
                        GridRow {
                            Text("AX subrole").foregroundStyle(.secondary)
                            Text(element.subrole ?? "none")
                                .font(.body.monospaced())
                        }
                        GridRow {
                            Text("Role description").foregroundStyle(.secondary)
                            Text(element.roleDescription ?? "none")
                        }
                        GridRow {
                            Text("Settable value").foregroundStyle(.secondary)
                            Text(element.valueAttributeSettable == true ? "yes" : "no")
                        }
                        GridRow {
                            Text("Selected range").foregroundStyle(.secondary)
                            Text(element.selectedTextRangeDescription ?? "unavailable")
                                .font(.body.monospaced())
                        }
                        GridRow {
                            Text("Safety").foregroundStyle(.secondary)
                            Text(element.isLikelySecureField ? "likely secure/sensitive, paste blocked" : "not flagged")
                                .foregroundStyle(element.isLikelySecureField ? .orange : .primary)
                        }
                    } else {
                        GridRow {
                            Text("AX element").foregroundStyle(.secondary)
                            Text(snapshot.axErrorMessage ?? "not captured")
                        }
                    }
                }
            } else {
                Text("No target captured yet.")
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var logView: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Run Log")
                .font(.headline)

            ScrollView {
                LazyVStack(alignment: .leading, spacing: 6) {
                    ForEach(viewModel.logEntries) { entry in
                        HStack(alignment: .top, spacing: 8) {
                            Text(entry.timestamp.formatted(date: .omitted, time: .standard))
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                                .frame(width: 78, alignment: .leading)
                            Text(entry.message)
                                .textSelection(.enabled)
                            Spacer(minLength: 0)
                        }
                    }
                }
                .padding(10)
            }
            .frame(minHeight: 120)
            .overlay {
                RoundedRectangle(cornerRadius: 6)
                    .stroke(Color.secondary.opacity(0.25))
            }
        }
    }
}

#Preview {
    ContentView(viewModel: SpikeViewModel())
}
