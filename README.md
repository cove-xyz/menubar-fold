# Menu Bar Fold

One menu bar toggle that hides rarely used icons on macOS 27 (Golden Gate). Apps keep running.
Native Swift, AppKit only, no dependencies. No permissions, except Accessibility if you use the Spotlight key.

## Use

1. `./build.sh`, then copy `build/Menu Bar Fold.app` to `/Applications` and open it.
2. Click the chevron to reveal. A thin divider appears just left of it.
3. Command-drag icons you rarely use to the **left** of the divider; keep the rest to the right.
   You can Command-drag the divider and chevron too. macOS remembers positions.
4. Click the chevron to hide. Right-click it for the shortcut cheat sheet (and Quit).

To start at login: System Settings → General → Login Items → add the app.

## Hotkeys

⌃⌥ + first letter opens an app (`Sources/AppKeys.swift`): **M** Muse, **C** Claude, **G** ChatGPT,
**B** Beeper, **N** Granola, **W** Chrome, **S** Slack, **T** Warp, **P** Spotify. Carbon hot keys, no permissions.

**⌃⌥Space** opens Spotlight. macOS 27 has no Spotlight app to launch, so the app presses ⌘Space for
you, which needs Accessibility permission: the first press brings up the macOS prompt (System Settings →
Privacy & Security → Accessibility). The build is ad-hoc signed, so after a rebuild macOS stops honouring
the old grant: remove Menu Bar Fold from that list and add it again. If you moved Spotlight off ⌘Space,
change the key in `openSpotlight()`.

The right-click cheat sheet also lists window keys that come from other apps:
[Rectangle](https://rectangleapp.com) halves (⌃⌥ arrows), quadrants (⌃⌥ U I J K), maximize (⌃⌥↩),
other screen (⌃⌥⌘ ← →); macOS's ⌘` (next window of the same app) and ⌥⌘D (Dock).

## How it works (and why Ice broke)

On macOS 27 a single `MenuBarAgent` process draws one menu bar window per display, and status
items no longer get their own windows — which is what Ice and older managers moved around.
MenuBarAgent instead moves items that don't fit into its own `«` overflow, starting from the left.

Hiding = setting the divider's `NSStatusItem.length` wider than the free space. It no longer fits,
so it and everything left of it go into the overflow. Revealing = shrinking it back to 12pt.
The chevron sits right of the divider and stays visible. Public API only.

Verified on macOS 27.2 (26B123), 1512pt notched display, 2026-10-31.

## Limits

- **Width cap.** MenuBarAgent discards items wider than about half the display (740pt worked,
  755pt was dropped on a 1512pt screen). The divider uses `min(space right of notch, width/2 − 40)`.
  If it were ever dropped, everything just shows — it fails open.
- **Wide external displays without a notch.** One item can't be wider than about half the smallest
  display, but a wide external display can have more free space than that, so a lone divider would
  fit there and leave the icons showing. While hidden, the app adds blank spacer items next to the
  toggle until their total is wider than the widest display. A new item's `Preferred Position` is
  its distance in points from the right edge, so they're placed from the toggle's actual frame.
  On a wide display one spacer may stay on screen as blank space.
- While hidden, the system `«` may disappear; use the chevron.
- Clock, Control Center and other system items can't be hidden this way.
- The first-launch placement uses the undocumented `NSStatusItem Preferred Position <name>`
  default (still honoured on 27.2). If a future macOS ignores it, the pair just appears at the
  far left — Command-drag it into place.

## License

MIT. See [LICENSE](LICENSE).
