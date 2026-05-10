import Foundation

/// Simple local transcriber stub that simulates ASR and writes a TaskIntent JSON.
/// In real system this would call into local ASR (whisper.cpp / WhisperKit) and a prompt-engine.

public struct Transcriber {
    /// Process audio with a local ASR if available (whisper CLI), otherwise fallback to simulated transcript.
    public static func process(audioURL: URL) {
        let fm = FileManager.default
        let workDir = URL(fileURLWithPath: fm.currentDirectoryPath).appendingPathComponent("work", isDirectory: true)
        try? fm.createDirectory(at: workDir, withIntermediateDirectories: true)

        if let transcript = runWhisperIfAvailable(audioURL: audioURL, workDir: workDir) {
            writeIntent(from: transcript, workDir: workDir)
            return
        }

        // Fallback simulated transcript
        let ts = ISO8601DateFormatter().string(from: Date())
        let transcript = "[SIMULATED TRANSCRIPT at \(ts)]"
        let transcriptFile = workDir.appendingPathComponent("transcript_\(Int(Date().timeIntervalSince1970)).txt")
        try? transcript.write(to: transcriptFile, atomically: true, encoding: .utf8)
        writeIntent(from: transcript, workDir: workDir)
    }

    private static func which(_ cmd: String) -> String? {
        let p = Process()
        p.launchPath = "/usr/bin/which"
        p.arguments = [cmd]
        let pipe = Pipe()
        p.standardOutput = pipe
        do {
            try p.run()
            p.waitUntilExit()
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            if let out = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines), !out.isEmpty {
                return out
            }
        } catch {
            return nil
        }
        return nil
    }

    private static func runWhisperIfAvailable(audioURL: URL, workDir: URL) -> String? {
        // Prefer `whisper` CLI (openai/whisper). Ensure ffmpeg is installed.
        guard let whisperPath = which("whisper") else {
            return nil
        }

        let model = ProcessInfo.processInfo.environment["ASR_MODEL"] ?? "small"
        let p = Process()
        p.launchPath = "/usr/bin/env"
        p.arguments = ["whisper", audioURL.path, "--model", model, "--task", "transcribe", "--language", "en", "--output_dir", workDir.path]
        let pipe = Pipe()
        p.standardOutput = pipe
        p.standardError = pipe
        do {
            try p.run()
            p.waitUntilExit()
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            if let out = String(data: data, encoding: .utf8) {
                print("Transcriber: whisper output:\n\(out)")
            }
        } catch {
            print("Transcriber: failed to run whisper: \(error)")
            return nil
        }

        // Expected output file: workDir/<audiofilename>.txt
        let base = audioURL.deletingPathExtension().lastPathComponent
        let txtFile = workDir.appendingPathComponent('\(base).txt')
        if FileManager.default.fileExists(atPath: txtFile.path) {
            if let transcript = try? String(contentsOf: txtFile, encoding: .utf8) {
                return transcript
            }
        }
        return nil
    }

    private static func writeIntent(from transcript: String, workDir: URL) {
        let transcriptFile = workDir.appendingPathComponent("transcript_\(Int(Date().timeIntervalSince1970)).txt")
        try? transcript.write(to: transcriptFile, atomically: true, encoding: .utf8)

        let intent: [String: Any] = [
            "schema_version": "voicebrief.task_intent.v1",
            "source_spans": [["field": "objective", "transcript_range": [0, 1]]],
            "objective": ["value": transcript, "confidence": 0.9, "provenance": "spoken"],
            "task_type": "generic",
            "target_surface": "generic",
            "execution_mode": "unknown",
            "constraints": [],
            "desired_output": "",
            "success_criteria": [],
            "non_goals": [],
            "context_items": [],
            "artifacts": [],
            "permissions": ["may_edit_files": false, "may_run_commands": false, "may_use_network": false],
            "ambiguities": [],
            "assumptions": [],
            "safety_flags": []
        ]

        let jsonFile = workDir.appendingPathComponent("taskintent_\(Int(Date().timeIntervalSince1970)).json")
        if let data = try? JSONSerialization.data(withJSONObject: intent, options: [.prettyPrinted]) {
            try? data.write(to: jsonFile)
            print("Transcriber: wrote transcript to \(transcriptFile.path) and TaskIntent to \(jsonFile.path)")
        } else {
            print("Transcriber: failed to serialize TaskIntent")
        }
    }
}
