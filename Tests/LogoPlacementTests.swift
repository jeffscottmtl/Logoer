import AppKit

@main
struct LogoPlacementTests {
    static func main() {
        _ = NSApplication.shared
        NSApp.setActivationPolicy(.accessory)
        guard let screen = NSScreen.screens.first else { fatalError("A display is required") }
        // Negative and vertically offset display coordinates must stay absolute.
        let cases: [(NSRect, NSRect, NSRect)] = [
            (NSRect(x: -1920, y: 400, width: 1920, height: 1080),
             NSRect(x: -1920, y: 450, width: 1920, height: 1006),
             NSRect(x: -1905, y: 1456.5, width: 24, height: 24)),
            (NSRect(x: 1710, y: -1080, width: 1920, height: 1080),
             NSRect(x: 1710, y: -1080, width: 1920, height: 1056),
             NSRect(x: 1725, y: -23.5, width: 24, height: 24)),
        ]
        for (frame, visible, expected) in cases {
            precondition(LogoWindow.logoFrame(screenFrame: frame, visibleFrame: visible) == expected,
                         "Display arrangement or Dock position changed the logo anchor")
        }
        print("PASS: menu bar geometry works for displays to the left, above, and below")
        let frame = NSRect(x: 0, y: 0, width: 1710, height: 1107)
        let visible = NSRect(x: 0, y: 0, width: 1710, height: 1072)
        precondition(LogoWindow.logoFrame(screenFrame: frame, visibleFrame: frame, minimumMenuBarHeight: 35)
                     == LogoWindow.logoFrame(screenFrame: frame, visibleFrame: visible),
                     "Hiding the menu bar must not move the anchor")
        print("PASS: hiding the menu bar preserves its vertical anchor")
        let window = LogoWindow(screen: screen)
        window.backgroundColor = .clear
        window.isOpaque = false
        let expected = LogoWindow.logoFrame(screenFrame: screen.frame, visibleFrame: screen.visibleFrame)
        precondition(window.frame == expected, "Initial placement must match menu bar geometry")
        window.orderFront(nil)
        // Reproduce the observed position, then run the same repair as the app's poll.
        window.setFrameOrigin(NSPoint(x: screen.frame.maxX - 24, y: screen.frame.midY - 12))
        window.restorePlacement(on: screen)
        guard window.frame == expected else {
            print("FAIL: displaced logo stayed at \(window.frame); expected \(expected)")
            window.close()
            exit(1)
        }
        print("PASS: a displaced logo returns to the menu bar")
        window.setFrame(NSRect(x: 250, y: 250, width: 80, height: 80), display: false)
        window.restorePlacement(on: screen)
        precondition(window.frame == expected, "Window resizing must also be repaired")
        print("PASS: a resized logo returns to its 24-point frame")
        precondition(!window.restorePlacement(on: screen), "Correct placement must not cause another move")
        print("PASS: correct placement does not trigger a redundant move")
        window.close()
        for _ in 0..<20 {
            let overlay = LogoWindow(screen: screen)
            overlay.close()
        }
        print("PASS: overlay windows can be recreated and closed repeatedly")
    }
}
