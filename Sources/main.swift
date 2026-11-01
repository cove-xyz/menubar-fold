import AppKit

// How hiding works on macOS 27: MenuBarAgent moves status items that don't fit into its
// own "«" overflow, starting from the left. Widening the divider past the free space makes
// the divider, and everything left of it, overflow. The toggle sits to its right and stays.
// Only public API (NSStatusItem.length); no Accessibility permission needed.

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var toggle: NSStatusItem!
    private var divider: NSStatusItem!
    private var hidden = false
    private let dividerShownLength: CGFloat = 12

    func applicationDidFinishLaunching(_ notification: Notification) {
        // First launch only: put the pair together, divider left of toggle (larger value =
        // further left). After that macOS keeps wherever you Command-drag them.
        let defaults = UserDefaults.standard
        if defaults.object(forKey: "NSStatusItem Preferred Position Divider") == nil {
            defaults.set(300, forKey: "NSStatusItem Preferred Position Divider")
            defaults.set(299, forKey: "NSStatusItem Preferred Position Toggle")
        }

        toggle = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        toggle.autosaveName = "Toggle"
        toggle.button?.target = self
        toggle.button?.action = #selector(toggleClicked)
        toggle.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
        toggle.button?.setAccessibilityLabel("Hide or show menu bar items")

        divider = NSStatusBar.system.statusItem(withLength: dividerShownLength)
        divider.autosaveName = "Divider"
        divider.button?.image = Self.dividerImage
        divider.button?.setAccessibilityLabel("Menu bar divider")

        NotificationCenter.default.addObserver(self, selector: #selector(screensChanged),
            name: NSApplication.didChangeScreenParametersNotification, object: nil)

        registerAppKeys()
        setHidden(true)
    }

    // Wide enough to never fit, narrow enough not to be discarded: MenuBarAgent drops items
    // wider than about half the display (740pt worked, 755pt was dropped on a 1512pt screen).
    private var hiddenLength: CGFloat {
        guard let screen = NSScreen.main else { return 500 }
        let cap = screen.frame.width / 2 - 40
        // On a notched display status items only live right of the notch.
        if let right = screen.auxiliaryTopRightArea { return min(right.width, cap) }
        return cap
    }

    private func setHidden(_ hide: Bool) {
        hidden = hide
        divider.length = hide ? hiddenLength : dividerShownLength
        let symbol = hide ? "chevron.compact.left" : "chevron.compact.right"
        toggle.button?.image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)
    }

    @objc private func toggleClicked() {
        if NSApp.currentEvent?.type == .rightMouseUp {
            let menu = shortcutsMenu()
            menu.addItem(.separator())
            menu.addItem(withTitle: "Quit Menu Bar Fold", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
            toggle.menu = menu
            toggle.button?.performClick(nil)
            toggle.menu = nil
        } else {
            setHidden(!hidden)
        }
    }

    @objc private func screensChanged() {
        if hidden { divider.length = hiddenLength }
    }

    private static let dividerImage: NSImage = {
        let image = NSImage(size: NSSize(width: 2, height: 16), flipped: false) { rect in
            NSColor.black.withAlphaComponent(0.5).setFill()
            NSBezierPath(roundedRect: rect, xRadius: 1, yRadius: 1).fill()
            return true
        }
        image.isTemplate = true
        return image
    }()
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
