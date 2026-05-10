import Foundation
import AVFoundation

public class Recorder {
    public static let shared = Recorder()

    private let engine = AVAudioEngine()
    private var file: AVAudioFile?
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
        file = nil
        isRecording = false
        print("Recorder: stopped recording")
    }

    public func toggleRecording(to url: URL) throws {
        if isRecording {
            stopRecording()
        } else {
            try startRecording(to: url)
        }
    }
}
