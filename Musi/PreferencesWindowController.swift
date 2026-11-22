import AppKit
import SwiftUI

class PreferencesWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

class PreferencesWindowController: NSWindowController {
    convenience init(musicController: MusicController) {
        // 540x600 card + 24px transparent shadow margin on each side = 588x648
        let window = PreferencesWindow(
            contentRect: NSRect(x: 0, y: 0, width: 588, height: 648),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        
        window.title = "Musi Settings"
        window.isMovableByWindowBackground = true
        window.isReleasedWhenClosed = false
        
        window.backgroundColor = .clear
        window.isOpaque = false
        window.hasShadow = false // Disables the harsh rectangular AppKit shadow that bled through the glass
        window.level = .floating
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        window.animationBehavior = .documentWindow
        
        self.init(window: window)
        
        let viewModel = SettingsViewModel(musicController: musicController)
        let contentView = PreferencesView(viewModel: viewModel)
        let hostingView = NSHostingView(rootView: contentView)
        hostingView.wantsLayer = true
        window.contentView = hostingView
        window.center()
    }
}
