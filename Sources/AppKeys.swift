import AppKit
import Carbon.HIToolbox

// ⌃⌥ + letter opens (or brings forward) an app. Carbon hot keys need no permissions.
// Window tiling (⌃⌥ arrows, U I J K) is Rectangle's; the cheat sheet just lists it.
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
        if id.id == spotlightHotKeyID { openSpotlight() } else { openApp(appKeys[Int(id.id)].bundleID) }
        return noErr
    }, 1, &pressed, nil, nil)

    for (index, entry) in appKeys.enumerated() {
        var ref: EventHotKeyRef?
        let id = EventHotKeyID(signature: OSType(0x464F_4C44), id: UInt32(index)) // "FOLD"
        let status = RegisterEventHotKey(UInt32(entry.key), UInt32(controlKey | optionKey), id,
                                         GetApplicationEventTarget(), 0, &ref)
        if status != noErr { NSLog("⌃⌥\(entry.letter) is taken by another app (status \(status))") }
    }

    var ref: EventHotKeyRef?
    let id = EventHotKeyID(signature: OSType(0x464F_4C44), id: spotlightHotKeyID)
    let status = RegisterEventHotKey(UInt32(kVK_Space), UInt32(controlKey | optionKey), id,
                                     GetApplicationEventTarget(), 0, &ref)
    if status != noErr { NSLog("⌃⌥Space is taken by another app (status \(status))") }
}

// The right-click menu doubles as the cheat sheet; clicking a row opens that app.
func shortcutsMenu() -> NSMenu {
    let menu = NSMenu()
    for entry in appKeys {
        let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: entry.bundleID)
        let name = url.map { FileManager.default.displayName(atPath: $0.path).replacingOccurrences(of: ".app", with: "") } ?? entry.bundleID
        let item = NSMenuItem(title: name, action: #selector(AppOpener.open(_:)), keyEquivalent: entry.letter.lowercased())
        item.keyEquivalentModifierMask = [.control, .option]
        item.representedObject = entry.bundleID
        item.target = AppOpener.shared
        if let url { item.image = NSWorkspace.shared.icon(forFile: url.path); item.image?.size = NSSize(width: 16, height: 16) }
        menu.addItem(item)
    }
    let spotlight = NSMenuItem(title: "Spotlight", action: #selector(AppOpener.spotlight), keyEquivalent: " ")
    spotlight.keyEquivalentModifierMask = [.control, .option]
    spotlight.target = AppOpener.shared
    spotlight.image = NSImage(systemSymbolName: "magnifyingglass", accessibilityDescription: nil)
    menu.addItem(spotlight)
    menu.addItem(.separator())
    for line in ["Halves: ⌃⌥ ← → ↑ ↓",
                 "Quadrants: ⌃⌥ U I  J K",
                 "Maximize: ⌃⌥ ↩",
                 "To other screen: ⌃⌥⌘ ← →",
                 "Next window, same app: ⌘`",
                 "Hide/show Dock: ⌥⌘D"] {
        let item = NSMenuItem(title: line, action: nil, keyEquivalent: "")
        item.isEnabled = false
        menu.addItem(item)
    }
    return menu
}

final class AppOpener: NSObject {
    static let shared = AppOpener()
    @objc func open(_ sender: NSMenuItem) { openApp(sender.representedObject as! String) }
    @objc func spotlight() { openSpotlight() }
}

// ⌃⌥Space opens Spotlight. On macOS 27 Spotlight has no app to launch (its panel lives inside
// Siri AI, and opening that shows the Siri window instead), so this presses Spotlight's own ⌘Space.
// Sending a key press is the one thing here that needs Accessibility permission.
private let spotlightHotKeyID = UInt32(appKeys.count)

private func openSpotlight() {
    let prompt = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
    guard AXIsProcessTrustedWithOptions(prompt) else { return } // macOS shows its "allow in Settings" prompt
    for keyDown in [true, false] {
        let event = CGEvent(keyboardEventSource: nil, virtualKey: CGKeyCode(kVK_Space), keyDown: keyDown)
        event?.flags = .maskCommand // only ⌘, even though ⌃⌥ are still held down
        event?.post(tap: .cghidEventTap)
    }
}

private func openApp(_ bundleID: String) {
    guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) else {
        NSLog("No app installed for \(bundleID)")
        return
    }
    NSWorkspace.shared.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration())
}
