# Menu Bar Fold

One menu bar toggle that hides rarely used icons on macOS 27 (Golden Gate). Apps keep running.
Native Swift, AppKit only, one source file, no dependencies, no permissions.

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

Window tiling on ⌃⌥ + arrows is a system setting (applies to apps opened after it's set):

```sh
E=$'\033'
defaults write -g NSUserKeyEquivalents -dict-add "${E}Window${E}Move & Resize${E}Left" $'^~\uF702'
defaults write -g NSUserKeyEquivalents -dict-add "${E}Window${E}Move & Resize${E}Right" $'^~\uF703'
defaults write -g NSUserKeyEquivalents -dict-add "${E}Window${E}Fill" $'^~\uF700'
defaults write -g NSUserKeyEquivalents -dict-add "${E}Window${E}Move & Resize${E}Return to Previous Size" $'^~\uF701'
```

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
- **Wide external displays without a notch.** If the free space left of the divider is wider than
  half the screen, the divider fits and those icons stay visible. Not an issue on the built-in display.
- While hidden, the system `«` may disappear; use the chevron.
- Clock, Control Center and other system items can't be hidden this way.
- The first-launch placement uses the undocumented `NSStatusItem Preferred Position <name>`
  default (still honoured on 27.2). If a future macOS ignores it, the pair just appears at the
  far left — Command-drag it into place.
