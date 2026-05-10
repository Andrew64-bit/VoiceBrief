import Foundation

/// Simple local transcriber stub that simulates ASR and writes a TaskIntent JSON.
/// In real system this would call into local ASR (whisper.cpp / WhisperKit) and a prompt-engine.

public struct Transcriber {
    public static func process(audioURL: URL) {
        let fm = FileManager.default
        let workDir = URL(fileURLWithPath: fm.currentDirectoryPath).appendingPathComponent("work", isDirectory: true)
        try? fm.createDirectory(at: workDir, withIntermediateDirectories: true)

        let ts = ISO8601DateFormatter().string(from: Date())
        let transcript = "[SIMULATED TRANSCRIPT at \(ts)]"

        // write simple transcript file
        let transcriptFile = workDir.appendingPathComponent("transcript_\(Int(Date().timeIntervalSince1970)).txt")
        try? transcript.write(to: transcriptFile, atomically: true, encoding: .utf8)

        // Build TaskIntent JSON using same schema as TaskIntent.swift
        let intent = [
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
        ] as [String : Any]

        let jsonFile = workDir.appendingPathComponent("taskintent_\(Int(Date().timeIntervalSince1970)).json")
        if let data = try? JSONSerialization.data(withJSONObject: intent, options: [.prettyPrinted]) {
            try? data.write(to: jsonFile)
            print("Transcriber: wrote transcript to \(transcriptFile.path) and TaskIntent to \(jsonFile.path)")
        } else {
            print("Transcriber: failed to serialize TaskIntent")
        }
    }
}
