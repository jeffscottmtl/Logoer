import AppKit
import os.log

/// An overlay belongs to a display even if the system moves it onto another one.
final class LogoWindow: NSWindow {
    let targetDisplayID: CGDirectDisplayID?
    private var menuBarHeight: CGFloat

    static func logoFrame(screenFrame: NSRect, visibleFrame: NSRect, minimumMenuBarHeight: CGFloat = 22) -> NSRect {
        let menuBarHeight = max(screenFrame.maxY - visibleFrame.maxY, minimumMenuBarHeight) - 1
        return NSRect(x: screenFrame.minX + 15,
                      y: screenFrame.maxY - menuBarHeight / 2 - 12,
                      width: 24, height: 24)
    }

    private static func visibleMenuBarHeight(on screen: NSScreen) -> CGFloat {
        var notchInset: CGFloat = 0
        if #available(macOS 12, *) { notchInset = screen.safeAreaInsets.top }
        return max(screen.frame.maxY - screen.visibleFrame.maxY,
                   notchInset, NSStatusBar.system.thickness)
    }

    init(screen: NSScreen) {
        targetDisplayID = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID
        menuBarHeight = Self.visibleMenuBarHeight(on: screen)
        super.init(contentRect: Self.logoFrame(screenFrame: screen.frame, visibleFrame: screen.visibleFrame,
                                               minimumMenuBarHeight: menuBarHeight),
                   styleMask: [.borderless], backing: .buffered, defer: false)
        isReleasedWhenClosed = false
        isMovable = false
        isMovableByWindowBackground = false
    }

    // This overlay intentionally occupies the menu bar, outside visibleFrame.
    // AppKit's normal frame constraint would push it below the menu bar.
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect {
        frameRect
    }

    @discardableResult
    func restorePlacement(on screen: NSScreen) -> Bool {
        precondition(Thread.isMainThread)
        // Full screen and auto-hide temporarily remove the menu bar from visibleFrame.
        // Retain its last visible height so that those transitions cannot move the anchor.
        let topInset = screen.frame.maxY - screen.visibleFrame.maxY
        if topInset > 0 {
            menuBarHeight = Self.visibleMenuBarHeight(on: screen)
        }
        let expected = Self.logoFrame(screenFrame: screen.frame, visibleFrame: screen.visibleFrame,
                                      minimumMenuBarHeight: menuBarHeight)
        guard frame != expected else { return false }
        os_log("Restoring logo on display %u from (%{public}.1f, %{public}.1f) to (%{public}.1f, %{public}.1f)",
               log: .default, type: .info, targetDisplayID ?? 0,
               Double(frame.minX), Double(frame.minY), Double(expected.minX), Double(expected.minY))
        setFrame(expected, display: true)
        return true
    }
}
