import AppKit
import SwiftUI

/// Manages the floating NSWindow that hosts the cat sprite overlay.
@MainActor
final class CatOverlayController {
    private var window: NSWindow?
    let catViewModel: CatViewModel

    init(catViewModel: CatViewModel) {
        self.catViewModel = catViewModel
        // Sleep handling is consolidated in AppDelegate to avoid duplicate observers
    }

    func show(mood: CatMood, position: CatPosition = .bottomRight) {
        catViewModel.transitionTo(mood)
        catViewModel.isVisible = true

        if window == nil {
            buildWindow(position: position)
        }
        window?.orderFront(nil)
    }

    func hide() {
        window?.orderOut(nil)
        catViewModel.isVisible = false
    }

    func updatePosition(_ position: CatPosition) {
        guard let screen = NSScreen.main else { return }
        window?.setFrameOrigin(origin(for: position, screen: screen))
    }

    // MARK: - Private

    private func buildWindow(position: CatPosition) {
        let size = NSSize(width: 120, height: 140)
        guard let screen = NSScreen.main ?? NSScreen.screens.first else { return }
        _ = screen // used below
        let frame = NSRect(origin: origin(for: position, screen: screen), size: size)

        let win = NSWindow(
            contentRect: frame,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        win.level = .floating
        win.isOpaque = false
        win.backgroundColor = .clear
        win.hasShadow = false
        win.ignoresMouseEvents = false
        win.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]

        let rootView = CatSpriteView(viewModel: catViewModel)
        win.contentView = NSHostingView(rootView: rootView)
        window = win
    }

    private func origin(for position: CatPosition, screen: NSScreen) -> NSPoint {
        let size = NSSize(width: 120, height: 140)
        let vf = screen.visibleFrame
        let margin: CGFloat = 16
        switch position {
        case .bottomRight: return NSPoint(x: vf.maxX - size.width - margin, y: vf.minY + margin)
        case .bottomLeft:  return NSPoint(x: vf.minX + margin, y: vf.minY + margin)
        case .topRight:    return NSPoint(x: vf.maxX - size.width - margin, y: vf.maxY - size.height - margin)
        case .topLeft:     return NSPoint(x: vf.minX + margin, y: vf.maxY - size.height - margin)
        }
    }
}
