import Cocoa
import AVFoundation
import Carbon

// Minimal status bar app that registers a global hotkey (Cmd+Shift+Space)
// and toggles recording using Recorder.shared. Intended as a prototype for FR-001.

func fourCharCode(_ code: String) -> OSType {
    var result: OSType = 0
    for c in code.utf8 {
        result = (result << 8) + OSType(c)
    }
    return result
}

class AppDelegate: NSObject, NSApplicationDelegate {
    var statusItem: NSStatusItem!
    var hotKeyRef: EventHotKeyRef?

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupStatusItem()
        requestMicrophonePermission()
        registerHotkey()
    }

    func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.title = "VoiceBrief"
        }
        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "Quit", action: #selector(quit), keyEquivalent: "q"))
        statusItem.menu = menu
    }

    @objc func quit() {
        NSApp.terminate(nil)
    }

    func requestMicrophonePermission() {
        Recorder.shared.requestPermission { granted in
            DispatchQueue.main.async {
                self.microphoneGranted = granted
                if !granted {
                    let alert = NSAlert()
                    alert.messageText = "Microphone permission required"
                    alert.informativeText = "VoiceBrief needs microphone access for dictation. You can enable it in System Settings -> Privacy & Security -> Microphone. The app will fallback to copy-only behavior if permission is denied."
                    alert.runModal()
                }
            }
        }
    }

    func registerHotkey() {
        var hotKeyID = EventHotKeyID(signature: fourCharCode("VBHK"), id: 1)

        // keyCode 49 = space; modifiers: cmd + shift
        let keyCode: UInt32 = 49
        let modifiers: UInt32 = UInt32(cmdKey) | UInt32(shiftKey)

        let status = RegisterEventHotKey(keyCode, modifiers, hotKeyID, GetEventDispatcherTarget(), 0, &hotKeyRef)
        if status != noErr {
            print("Status registering hotkey: \(status)")
        } else {
            print("Hotkey registered: Cmd+Shift+Space")
        }

        // Install handler
        var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetEventDispatcherTarget(), { (nextHandler, theEvent, userData) -> OSStatus in
            var hkCom = EventHotKeyID()
            GetEventParameter(theEvent, UInt32(kEventParamDirectObject), UInt32(typeEventHotKeyID), nil, MemoryLayout<EventHotKeyID>.size, nil, &hkCom)
            DispatchQueue.main.async {
                do {
                    let outURL = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("voicebrief_recording.caf")

                    // Measure latency for start/stop
                    let t0 = CFAbsoluteTimeGetCurrent()

                    if let micGranted = Optional(self.microphoneGranted), !micGranted {
                        // Fallback copy-only: write placeholder transcript to clipboard
                        let pasteboard = NSPasteboard.general
                        pasteboard.clearContents()
                        let ts = ISO8601DateFormatter().string(from: Date())
                        pasteboard.setString("[COPY_ONLY TRANSCRIPT at \(ts)]", forType: .string)
                        logLatency(delta: 0.0)
                        print("Fallback: microphone not granted; copied placeholder transcript to clipboard")
                    } else {
                        try Recorder.shared.toggleRecording(to: outURL)
                        let t1 = CFAbsoluteTimeGetCurrent()
                        let delta = t1 - t0
                        logLatency(delta: delta)
                    }
                } catch {
                    print("Error toggling recording: \(error)")
                }
            }
            return noErr
        }, 1, &eventType, nil, nil)
    }

    func logLatency(delta: CFTimeInterval) {
        let fm = FileManager.default
        let workDir = URL(fileURLWithPath: fm.currentDirectoryPath).appendingPathComponent("work", isDirectory: true)
        try? fm.createDirectory(at: workDir, withIntermediateDirectories: true)
        let file = workDir.appendingPathComponent("recording_latency.log")
        let line = "\(ISO8601DateFormatter().string(from: Date())) - latency_seconds: \(String(format: "%.5f", delta))\n"
        if let data = line.data(using: .utf8) {
            if fm.fileExists(atPath: file.path) {
                if let handle = try? FileHandle(forWritingTo: file) {
                    handle.seekToEndOfFile()
                    handle.write(data)
                    try? handle.close()
                }
            } else {
                try? data.write(to: file)
            }
        }
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
