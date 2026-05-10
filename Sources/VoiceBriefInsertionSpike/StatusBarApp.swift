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
                if !granted {
                    let alert = NSAlert()
                    alert.messageText = "Microphone permission required"
                    alert.informativeText = "VoiceBrief needs microphone access for dictation. You can enable it in System Settings -> Privacy & Security -> Microphone."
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
                    try Recorder.shared.toggleRecording(to: outURL)
                } catch {
                    print("Error toggling recording: \(error)")
                }
            }
            return noErr
        }, 1, &eventType, nil, nil)
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
