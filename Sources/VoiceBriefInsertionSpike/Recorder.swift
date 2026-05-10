import Foundation
import AVFoundation

public class Recorder {
    public static let shared = Recorder()

    private let engine = AVAudioEngine()
    private var file: AVAudioFile?
    private var outputURL: URL?
    private var isRecording = false

    public init() {}

    public func requestPermission(completion: @escaping (Bool) -> Void) {
        #if os(macOS)
        let device = AVCaptureDevice.default(for: .audio)
        if let device = device {
            device.requestAccess(for: .audio) { granted in
                completion(granted)
            }
        } else {
            completion(false)
        }
        #else
        completion(true)
        #endif
    }

    public func startRecording(to url: URL) throws {
        guard !isRecording else { return }

        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)

        file = try AVAudioFile(forWriting: url, settings: format.settings)
        outputURL = url

        input.installTap(onBus: 0, bufferSize: 4096, format: format) { buffer, when in
            do {
                try self.file?.write(from: buffer)
            } catch {
                print("Recorder: failed to write buffer: \(error)")
            }
        }

        try engine.start()
        isRecording = true
        print("Recorder: started recording to \(url.path)")
    }

    public func stopRecording() {
        guard isRecording else { return }
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
        let finishedURL = outputURL
        file = nil
        outputURL = nil
        isRecording = false
        print("Recorder: stopped recording")

        // Kick off transcription and TaskIntent generation asynchronously
        if let audioURL = finishedURL {
            DispatchQueue.global(qos: .background).async {
                Transcriber.process(audioURL: audioURL)
            }
        }
    }

    public func toggleRecording(to url: URL) throws {
        if isRecording {
            stopRecording()
        } else {
            try startRecording(to: url)
        }
    }
}
