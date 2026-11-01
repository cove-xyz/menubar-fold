import AppKit
import Carbon.HIToolbox

// ⌃⌥ + letter opens (or brings forward) an app. Carbon hot keys need no permissions.
// Window tiling on ⌃⌥ + arrows is a system setting, not code: see README.
let appKeys: [(key: Int, letter: String, bundleID: String)] = [
    (kVK_ANSI_M, "M", "com.meta.endo"),                    // Muse
    (kVK_ANSI_C, "C", "com.anthropic.claudefordesktop"),   // Claude
    (kVK_ANSI_G, "G", "com.openai.codex"),                 // ChatGPT
    (kVK_ANSI_B, "B", "com.automattic.beeper.desktop"),    // Beeper
    (kVK_ANSI_N, "N", "com.granola.app"),                  // Granola (meeting notes)
    (kVK_ANSI_W, "W", "com.google.Chrome"),                // Chrome (web)
    (kVK_ANSI_S, "S", "com.tinyspeck.slackmacgap"),        // Slack
    (kVK_ANSI_T, "T", "dev.warp.Warp-Stable"),            // Warp (terminal)
    (kVK_ANSI_P, "P", "com.spotify.client"),              // Spotify (play)
]

func registerAppKeys() {
    var pressed = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
    InstallEventHandler(GetApplicationEventTarget(), { _, event, _ in
        var id = EventHotKeyID()
        GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                          nil, MemoryLayout<EventHotKeyID>.size, nil, &id)
        openApp(appKeys[Int(id.id)].bundleID)
        return noErr
    }, 1, &pressed, nil, nil)

    for (index, entry) in appKeys.enumerated() {
        var ref: EventHotKeyRef?
        let id = EventHotKeyID(signature: OSType(0x464F_4C44), id: UInt32(index)) // "FOLD"
        let status = RegisterEventHotKey(UInt32(entry.key), UInt32(controlKey | optionKey), id,
                                         GetApplicationEventTarget(), 0, &ref)
        if status != noErr { NSLog("⌃⌥\(entry.letter) is taken by another app (status \(status))") }
    }
}

private func openApp(_ bundleID: String) {
    guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) else {
        NSLog("No app installed for \(bundleID)")
        return
    }
    NSWorkspace.shared.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration())
}
