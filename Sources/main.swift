import AppKit

// How hiding works on macOS 27: MenuBarAgent moves status items that don't fit into its
// own "«" overflow, starting from the left. Widening the divider past the free space makes
// the divider, and everything left of it, overflow. The toggle sits to its right and stays.
// Only public API (NSStatusItem.length); no Accessibility permission needed.

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var toggle: NSStatusItem!
    private var divider: NSStatusItem!
    // Extra wide items next to the divider, only present while hidden. One item can't be wider than
    // about half the smallest display, but a wide notchless external display can have more free
    // space than that, so a single divider would fit there and leave the icons visible. Several
    // spacers that each fit under the cap add up to more than any display's width.
    private var spacers: [NSStatusItem] = []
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

    // Narrow enough not to be discarded on ANY display: MenuBarAgent drops items wider than
    // about half the display (740pt worked, 755pt was dropped on a 1512pt screen). The same item
    // is drawn on every display, so the smallest one sets the cap.
    private var hiddenLength: CGFloat {
        let caps = NSScreen.screens.map { screen -> CGFloat in
            let cap = screen.frame.width / 2 - 40
            // On a notched display status items only live right of the notch.
            if let right = screen.auxiliaryTopRightArea { return min(right.width, cap) }
            return cap
        }
        return caps.min() ?? 500
    }

    private func setHidden(_ hide: Bool) {
        hidden = hide
        removeSpacers()
        divider.length = hide ? hiddenLength : dividerShownLength
        // No line while hidden: on a wide display the divider can stay on screen as blank space.
        divider.button?.image = hide ? nil : Self.dividerImage
        let symbol = hide ? "chevron.compact.left" : "chevron.compact.right"
        toggle.button?.image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)
        // Spacers go in once the toggle has settled into place, since they're positioned from it.
        if hide { DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in self?.addSpacers() } }
    }

    // A new status item's "Preferred Position" is its distance in points from the right edge of
    // the menu bar. Putting spacers just past the toggle's left edge drops them between the hidden
    // icons and the toggle, which is the only place they work.
    private func addSpacers() {
        guard hidden, spacers.isEmpty else { return }
        let length = hiddenLength
        let count = spacerCount(length) - 1
        guard count > 0, let window = toggle.button?.window, let screen = window.screen else { return }
        let distance = screen.frame.maxX - window.frame.minX
        let defaults = UserDefaults.standard
        for i in 0..<count {
            let name = "Spacer\(i + 1)"
            defaults.set(Double(distance) + 1, forKey: "NSStatusItem Preferred Position \(name)")
            defaults.removeObject(forKey: "NSStatusItem Visible \(name)")
            let item = NSStatusBar.system.statusItem(withLength: length)
            item.autosaveName = name
            item.button?.setAccessibilityLabel("Menu bar spacer")
            spacers.append(item)
        }
    }

    private func removeSpacers() {
        spacers.forEach { NSStatusBar.system.removeStatusItem($0) }
        spacers.removeAll()
    }

    // Enough wide items that together they're wider than the widest display, so they can't all fit.
    private func spacerCount(_ length: CGFloat) -> Int {
        let widest = NSScreen.screens.map(\.frame.width).max() ?? 0
        return max(1, Int((widest / length).rounded(.up)))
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
        if hidden { setHidden(true) }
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
