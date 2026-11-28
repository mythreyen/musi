import AppKit
import SwiftUI
import Combine

class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    var statusItem: NSStatusItem!
    var panel: MusicBarPanel!
    var lyricsPanel: MusicBarPanel!
    
    var musicController: MusicController!
    var preferencesController: PreferencesWindowController?
    var eventMonitor: Any?

    private var menuBarAnimator: MenuBarAnimator?
    private var cancellables = Set<AnyCancellable>()
    private var isResizingPanel = false
    private var isHidingMainPanel = false
    private var isUpdatingLyricsFrame = false
    
    // Panel state tracking
    private enum LyricsSide { case left, right }
    private var currentLyricsSide: LyricsSide = .right
    
    private enum PanelSide { case left, right, center, topMiddle }
    private var currentPanelSide: PanelSide = .center

    func applicationDidFinishLaunching(_ notification: Notification) {
        if CommandLine.arguments.contains("--snapshot") {
            SnapshotGenerator.generateAll()
            exit(0)
        }

        musicController = MusicController()

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.action = #selector(statusItemClicked(_:))
            button.target = self
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }
        
        menuBarAnimator = MenuBarAnimator(statusItem: statusItem, musicController: musicController)

        // Initialize Panels
        panel = MusicBarPanel()
        panel.delegate = self
        let playerHosting = NSHostingView(rootView: PlayerView().environmentObject(musicController))
        playerHosting.sizingOptions = []
        panel.contentView = playerHosting
        
        lyricsPanel = MusicBarPanel()
        lyricsPanel.delegate = self
        let lyricsHosting = NSHostingView(rootView: LyricsWindowView().environmentObject(musicController))
        lyricsHosting.sizingOptions = []
        lyricsPanel.contentView = lyricsHosting

        setupObservers()
        setupEventMonitors()
        
        // Hotkey Setup (Clean Carbon API registration, zero global keylogging)
        HotKeyManager.shared.action = { [weak self] in self?.toggleMainPanel() }
        HotKeyManager.shared.playPauseAction = { [weak self] in self?.musicController.togglePlayPause() }
        HotKeyManager.shared.nextTrackAction = { [weak self] in self?.musicController.nextTrack() }
        HotKeyManager.shared.prevTrackAction = { [weak self] in self?.musicController.previousTrack() }
        HotKeyManager.shared.registerSavedHotKey()

        // Automatically present the main player panel on launch
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { [weak self] in
            self?.showMainPanel(side: .center)
        }

        if CommandLine.arguments.contains("--settings") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in
                self?.openPreferences()
            }
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !panel.isVisible {
            showMainPanel(side: .center)
        } else {
            openPreferences()
        }
        return true
    }

    // MARK: - Setup Observers & Monitors
    
    private func setupObservers() {
        musicController.$playerStyle
            .receive(on: RunLoop.main)
            .sink { [weak self] in
                self?.updatePanelSize(for: $0, playlistExpanded: self?.musicController.playlistExpanded ?? false)
            }
            .store(in: &cancellables)

        musicController.$playlistExpanded
            .receive(on: RunLoop.main)
            .sink { [weak self] in
                guard let self = self else { return }
                self.updatePanelSize(for: self.musicController.playerStyle, playlistExpanded: $0)
            }
            .store(in: &cancellables)
            
        musicController.$showLyrics
            .receive(on: RunLoop.main)
            .sink { [weak self] show in
                self?.toggleLyricsPanel(show: show)
            }
            .store(in: &cancellables)
            
        musicController.$isWindowLocked
            .receive(on: RunLoop.main)
            .sink { [weak self] isLocked in
                self?.panel.isMovableByWindowBackground = !isLocked
                self?.panel.isMovable = !isLocked
            }
            .store(in: &cancellables)
            
        musicController.$isLyricsWindowLocked
            .receive(on: RunLoop.main)
            .sink { [weak self] isLocked in
                self?.lyricsPanel.isMovableByWindowBackground = !isLocked
                self?.lyricsPanel.isMovable = !isLocked
            }
            .store(in: &cancellables)

        musicController.$isLyricsMagnetic
            .receive(on: RunLoop.main)
            .sink { [weak self] isMagnetic in
                guard let self = self else { return }
                if isMagnetic {
                    NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .default)
                    if self.musicController.showLyrics {
                        if !self.panel.isVisible {
                            self.showMainPanel(side: self.currentPanelSide)
                        } else {
                            self.updateLyricsPanelPosition(animate: true, forceSnap: true)
                            self.panel.addChildWindow(self.lyricsPanel, ordered: .above)
                        }
                    }
                } else {
                    self.panel.removeChildWindow(self.lyricsPanel)
                }
            }
            .store(in: &cancellables)
            
        NotificationCenter.default.publisher(for: NSApplication.didResignActiveNotification)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                guard let self else { return }
                if self.panel.isVisible && !self.musicController.isPinned {
                    self.hideMainPanel()
                }
                if self.lyricsPanel.isVisible && !self.musicController.isLyricsPinned {
                    self.musicController.showLyrics = false
                }
            }
            .store(in: &cancellables)
    }
    
    private func setupEventMonitors() {
        eventMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            guard let self else { return }
            let mouseLoc = NSEvent.mouseLocation
            
            let clickedMain = self.panel.isVisible && self.panel.frame.contains(mouseLoc)
            let clickedLyrics = self.lyricsPanel.isVisible && self.lyricsPanel.frame.contains(mouseLoc)
            let clickedButton = self.statusItem.button?.window?.frame.contains(mouseLoc) ?? false
            
            if clickedMain || clickedLyrics || clickedButton { return }
            
            if self.panel.isVisible && !self.musicController.isPinned {
                self.hideMainPanel()
            }
            if self.lyricsPanel.isVisible && !self.musicController.isLyricsPinned {
                self.musicController.showLyrics = false
            }
        }
        
        // Local hotkeys when Musi panels are active (zero system-wide raw keylogging)
        NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            if self?.handleMediaHotkey(event) == true { return nil }
            return event
        }
    }

    // MARK: - Animation Engine
    
    @objc func statusItemClicked(_ sender: NSStatusBarButton) {
        let event = NSApp.currentEvent
        if event?.type == .rightMouseUp || (event?.modifierFlags.contains(.control) == true) {
            showStatusContextMenu()
        } else {
            toggleMainPanel()
        }
    }

    @objc func toggleMainPanel() {
        if panel.isVisible { hideMainPanel() } else { showMainPanel(side: .center) }
    }

    private func showMainPanel(side: PanelSide) {
        guard let button = statusItem.button, let screen = button.window?.screen ?? NSScreen.main else { return }
        self.currentPanelSide = side
        
        let targetSize = getTargetSize(for: musicController.playerStyle, playlistExpanded: musicController.playlistExpanded)
        let gap: CGFloat = 12
        var targetX: CGFloat = 0, targetY: CGFloat = 0
        
        switch side {
        case .left:
            targetX = screen.visibleFrame.minX + gap
            targetY = screen.visibleFrame.maxY - targetSize.height - gap
        case .right:
            targetX = screen.visibleFrame.maxX - targetSize.width - gap
            targetY = screen.visibleFrame.maxY - targetSize.height - gap
        case .topMiddle:
            targetX = screen.visibleFrame.midX - (targetSize.width / 2)
            targetY = screen.visibleFrame.maxY - targetSize.height - gap
        case .center:
            let defaults = UserDefaults.standard
            var usedSavedAnchor = false
            if defaults.bool(forKey: "hasSavedAnchor") {
                let savedX = CGFloat(defaults.double(forKey: "anchorX"))
                let savedY = CGFloat(defaults.double(forKey: "anchorY"))
                let pointInActiveScreen = NSScreen.screens.contains { s in
                    s.visibleFrame.contains(NSPoint(x: savedX, y: savedY))
                }
                if pointInActiveScreen {
                    targetX = savedX - (targetSize.width / 2)
                    targetY = savedY - targetSize.height
                    usedSavedAnchor = true
                } else {
                    defaults.removeObject(forKey: "hasSavedAnchor")
                }
            }
            if !usedSavedAnchor {
                let btnRect = button.window?.convertToScreen(button.convert(button.bounds, to: nil)) ?? .zero
                targetX = btnRect.midX - (targetSize.width / 2)
                targetY = btnRect.minY - targetSize.height - 6
            }
        }

        // Clamp to screen bounds
        targetX = max(screen.visibleFrame.minX + 8, min(targetX, screen.visibleFrame.maxX - targetSize.width - 8))
        targetY = max(screen.visibleFrame.minY + 4, min(targetY, screen.visibleFrame.maxY - targetSize.height - 4))

        let finalFrame = NSRect(x: targetX, y: targetY, width: targetSize.width, height: targetSize.height)
        var startFrame = finalFrame
        
        switch side {
        case .left: startFrame.origin.x -= 20
        case .right: startFrame.origin.x += 20
        case .topMiddle: startFrame.origin.y += 20
        case .center: startFrame.origin.y += 15
        }

        isHidingMainPanel = false
        panel.setFrame(startFrame, display: false)
        panel.alphaValue = 0
        musicController.isUIVisible = true
        NSApp.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)

        if musicController.showLyrics {
            if musicController.isLyricsMagnetic {
                updateLyricsPanelPosition(animate: false, forceSnap: true)
                if !(panel.childWindows?.contains(lyricsPanel) ?? false) {
                    panel.addChildWindow(lyricsPanel, ordered: .above)
                }
            } else if lyricsPanel.isVisible {
                resizeStandaloneLyricsPanel(for: musicController.playerStyle, playlistExpanded: musicController.playlistExpanded, animate: true)
            }
        }

        isResizingPanel = true
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = 0.3
            ctx.timingFunction = CAMediaTimingFunction(controlPoints: 0.16, 1.0, 0.3, 1.0)
            panel.animator().setFrame(finalFrame, display: true)
            panel.animator().alphaValue = 1
        }, completionHandler: {
            self.isResizingPanel = false
        })
    }

    func hideMainPanel() {
        isHidingMainPanel = true
        musicController.playlistExpanded = false
        musicController.isUIVisible = lyricsPanel?.isVisible ?? false
        
        if panel.childWindows?.contains(lyricsPanel) == true {
            panel.removeChildWindow(lyricsPanel)
        }
        
        if lyricsPanel.isVisible {
            if musicController.isLyricsPinned {
                // If lyrics are pinned to desktop, keep them open as a standalone window
                // and unlink magnetic docking since the main music window is closing.
                if musicController.isLyricsMagnetic {
                    musicController.isLyricsMagnetic = false
                }
            } else {
                // If lyrics are not pinned to desktop, close them along with the main music window
                if musicController.isLyricsMagnetic {
                    musicController.isLyricsMagnetic = false
                }
                musicController.showLyrics = false
            }
        } else if musicController.isLyricsMagnetic {
            musicController.isLyricsMagnetic = false
        }
        
        var endFrame = panel.frame
        
        switch currentPanelSide {
        case .left: endFrame.origin.x -= 20
        case .right: endFrame.origin.x += 20
        case .topMiddle: endFrame.origin.y += 20
        case .center: endFrame.origin.y += 15
        }
        
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = 0.2
            ctx.timingFunction = CAMediaTimingFunction(controlPoints: 0.16, 1.0, 0.3, 1.0)
            panel.animator().setFrame(endFrame, display: true)
            panel.animator().alphaValue = 0
        }, completionHandler: {
            self.panel.orderOut(nil)
            self.isHidingMainPanel = false
        })
    }
    
    // MARK: - Lyrics Window Logic
    
    private func toggleLyricsPanel(show: Bool) {
        musicController.isUIVisible = (panel?.isVisible ?? false) || show
        if show {
            let target = calculateTargetLyricsFrame()
            let finalFrame = target.frame
            let startFrame = NSRect(x: finalFrame.minX, y: finalFrame.minY + 15, width: finalFrame.width, height: finalFrame.height)
            
            isUpdatingLyricsFrame = true
            if !lyricsPanel.isVisible {
                lyricsPanel.setFrame(startFrame, display: false)
                currentLyricsSide = target.side
            } else {
                lyricsPanel.setFrame(startFrame, display: true)
            }
            
            lyricsPanel.alphaValue = 0
            lyricsPanel.orderFront(nil)
            
            if musicController.isLyricsMagnetic {
                panel.addChildWindow(lyricsPanel, ordered: .above)
            }
            
            NSAnimationContext.runAnimationGroup({ ctx in
                ctx.duration = 0.3
                ctx.timingFunction = CAMediaTimingFunction(controlPoints: 0.16, 1.0, 0.3, 1.0)
                lyricsPanel.animator().setFrame(finalFrame, display: true)
                lyricsPanel.animator().alphaValue = 1
            }, completionHandler: {
                self.isUpdatingLyricsFrame = false
            })
        } else {
            let currentFrame = lyricsPanel.frame
            let endFrame = NSRect(x: currentFrame.minX, y: currentFrame.minY + 15, width: currentFrame.width, height: currentFrame.height)
            
            isUpdatingLyricsFrame = true
            NSAnimationContext.runAnimationGroup({ ctx in
                ctx.duration = 0.2
                ctx.timingFunction = CAMediaTimingFunction(controlPoints: 0.16, 1.0, 0.3, 1.0)
                lyricsPanel.animator().setFrame(endFrame, display: true)
                lyricsPanel.animator().alphaValue = 0
            }, completionHandler: {
                self.panel.removeChildWindow(self.lyricsPanel)
                self.lyricsPanel.orderOut(nil)
                self.isUpdatingLyricsFrame = false
            })
        }
    }
    
    private func calculateTargetLyricsFrame(forMainFrame mainFrameOverride: NSRect? = nil) -> (frame: NSRect, side: LyricsSide) {
        let mainFrame = mainFrameOverride ?? panel.frame
        let gap: CGFloat = 8
        let lWidth: CGFloat = 280
        let lHeight: CGFloat = mainFrameOverride != nil
            ? (mainFrame.height < 200 ? 380 : mainFrame.height)
            : targetLyricsHeight(for: musicController.playerStyle, playlistExpanded: musicController.playlistExpanded)
        
        guard let screen = panel.screen ?? NSScreen.main else {
            return (NSRect(x: mainFrame.maxX + gap, y: mainFrame.maxY - lHeight, width: lWidth, height: lHeight), .right)
        }
        
        var expectedSide: LyricsSide = .right
        var targetX = mainFrame.maxX + gap
        
        if targetX + lWidth > screen.visibleFrame.maxX {
            expectedSide = .left
            targetX = mainFrame.minX - lWidth - gap
        }
        
        if targetX < screen.visibleFrame.minX {
            let rightSpace = screen.visibleFrame.maxX - mainFrame.maxX
            let leftSpace = mainFrame.minX - screen.visibleFrame.minX
            if rightSpace > leftSpace {
                expectedSide = .right
                targetX = mainFrame.maxX + gap
            } else {
                expectedSide = .left
                targetX = mainFrame.minX - lWidth - gap
            }
        }
        
        var targetY = mainFrame.maxY - lHeight
        targetY = max(screen.visibleFrame.minY + 4, min(targetY, screen.visibleFrame.maxY - lHeight - 4))
        targetX = max(screen.visibleFrame.minX + 8, min(targetX, screen.visibleFrame.maxX - lWidth - 8))
        return (NSRect(x: targetX, y: targetY, width: lWidth, height: lHeight), expectedSide)
    }
    
    private func updateLyricsPanelPosition(animate: Bool, forceSnap: Bool = false) {
        guard panel.isVisible else { return }
        
        let target = calculateTargetLyricsFrame()
        let newFrame = target.frame
        let expectedSide = target.side
        
        let sideChanged = currentLyricsSide != expectedSide
        let sizeChanged = lyricsPanel.frame.size != newFrame.size
        let distance = hypot(lyricsPanel.frame.minX - newFrame.minX, lyricsPanel.frame.minY - newFrame.minY)
        
        if sideChanged || sizeChanged || (forceSnap && distance > 1.0) {
            currentLyricsSide = expectedSide
            
            if sideChanged && musicController.isLyricsMagnetic {
                NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .default)
            }
            
            let shouldAnimate = animate && !sideChanged
            
            isUpdatingLyricsFrame = true
            if shouldAnimate {
                NSAnimationContext.runAnimationGroup({ ctx in
                    ctx.duration = 0.4
                    ctx.timingFunction = CAMediaTimingFunction(controlPoints: 0.16, 1.0, 0.3, 1.0)
                    ctx.allowsImplicitAnimation = true
                    lyricsPanel.animator().setFrame(newFrame, display: true)
                }, completionHandler: {
                    self.isUpdatingLyricsFrame = false
                })
            } else {
                lyricsPanel.setFrame(newFrame, display: true)
                isUpdatingLyricsFrame = false
            }
        }
    }

    // MARK: - Window Delegate & Utilities
    
    func windowWillMove(_ notification: Notification) {
        if notification.object as? NSWindow == lyricsPanel,
           !isUpdatingLyricsFrame,
           !isResizingPanel,
           lyricsPanel.frame.contains(NSEvent.mouseLocation) {
            if musicController.isLyricsMagnetic {
                DispatchQueue.main.async { [weak self] in
                    self?.musicController.isLyricsMagnetic = false
                }
            }
        }
    }

    func windowDidMove(_ notification: Notification) {
        if notification.object as? NSWindow == panel, !isResizingPanel, !isHidingMainPanel, panel.isVisible {
            let anchorX = panel.frame.midX
            let anchorY = panel.frame.maxY
            UserDefaults.standard.set(Double(anchorX), forKey: "anchorX")
            UserDefaults.standard.set(Double(anchorY), forKey: "anchorY")
            UserDefaults.standard.set(true, forKey: "hasSavedAnchor")
            
            if musicController.showLyrics && musicController.isLyricsMagnetic {
                updateLyricsPanelPosition(animate: false, forceSnap: false)
            }
        }
    }
    
    private func getTargetSize(for style: PlayerStyle, playlistExpanded: Bool) -> NSSize {
        switch style {
        case .standard: return NSSize(width: 360, height: playlistExpanded ? 735 : 570)
        case .mini:     return NSSize(width: 500, height: 140)
        case .compact:  return NSSize(width: 260, height: 260)
        }
    }

    private func targetLyricsHeight(for style: PlayerStyle, playlistExpanded: Bool) -> CGFloat {
        switch style {
        case .standard: return playlistExpanded ? 735 : 570
        case .mini:     return 380
        case .compact:  return 260
        }
    }

    private func resizeStandaloneLyricsPanel(for style: PlayerStyle, playlistExpanded: Bool, animate: Bool) {
        guard lyricsPanel != nil, musicController.showLyrics, lyricsPanel.isVisible else { return }

        let targetSize = NSSize(width: 280, height: targetLyricsHeight(for: style, playlistExpanded: playlistExpanded))
        guard lyricsPanel.frame.size != targetSize else { return }

        let currentTopY = lyricsPanel.frame.maxY
        var newFrame = NSRect(
            x: lyricsPanel.frame.origin.x,
            y: currentTopY - targetSize.height,
            width: targetSize.width,
            height: targetSize.height
        )

        if let screen = lyricsPanel.screen ?? panel?.screen ?? NSScreen.main {
            newFrame.origin.y = max(screen.visibleFrame.minY + 4, min(newFrame.origin.y, screen.visibleFrame.maxY - targetSize.height - 4))
            newFrame.origin.x = max(screen.visibleFrame.minX + 8, min(newFrame.origin.x, screen.visibleFrame.maxX - targetSize.width - 8))
        }

        isUpdatingLyricsFrame = true
        if animate {
            NSAnimationContext.runAnimationGroup({ ctx in
                ctx.duration = 0.5
                ctx.timingFunction = CAMediaTimingFunction(controlPoints: 0.16, 1.0, 0.3, 1.0)
                ctx.allowsImplicitAnimation = true
                lyricsPanel.animator().setFrame(newFrame, display: true)
            }, completionHandler: {
                self.isUpdatingLyricsFrame = false
            })
        } else {
            lyricsPanel.setFrame(newFrame, display: true)
            isUpdatingLyricsFrame = false
        }
    }

    private func updatePanelSize(for style: PlayerStyle, playlistExpanded: Bool) {
        guard panel != nil, !isHidingMainPanel else { return }
        panel.styleMask.remove(.resizable)
        
        let targetSize = getTargetSize(for: style, playlistExpanded: playlistExpanded)
        let panelNeedsResize = panel.frame.size != targetSize

        let currentTopY = panel.frame.maxY
        let currentMidX = panel.frame.midX
        
        var frame = panel.frame
        frame.size = targetSize
        frame.origin.y = currentTopY - targetSize.height
        frame.origin.x = currentMidX - (targetSize.width / 2)

        if let screen = panel.screen ?? NSScreen.main {
            frame.origin.y = max(frame.origin.y, screen.visibleFrame.minY + 4)
            frame.origin.x = max(screen.visibleFrame.minX + 8, min(frame.origin.x, screen.visibleFrame.maxX - targetSize.width - 8))
        }

        guard panel.isVisible else {
            if panelNeedsResize {
                panel.setFrame(frame, display: false)
            }
            resizeStandaloneLyricsPanel(for: style, playlistExpanded: playlistExpanded, animate: true)
            return
        }

        let syncLyrics = musicController.showLyrics && musicController.isLyricsMagnetic && lyricsPanel.isVisible
        if !panelNeedsResize {
            if syncLyrics {
                updateLyricsPanelPosition(animate: true, forceSnap: true)
            } else {
                resizeStandaloneLyricsPanel(for: style, playlistExpanded: playlistExpanded, animate: true)
            }
            return
        }

        var lyricsTargetFrame: NSRect? = nil
        var sideChanged = false
        if syncLyrics {
            let target = calculateTargetLyricsFrame(forMainFrame: frame)
            sideChanged = currentLyricsSide != target.side
            currentLyricsSide = target.side
            lyricsTargetFrame = target.frame
            if panel.childWindows?.contains(lyricsPanel) == true {
                panel.removeChildWindow(lyricsPanel)
            }
        }

        isResizingPanel = true
        if syncLyrics { isUpdatingLyricsFrame = true }
        if sideChanged, let lFrame = lyricsTargetFrame {
            lyricsPanel.setFrame(lFrame, display: true)
        }
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = 0.5
            ctx.timingFunction = CAMediaTimingFunction(controlPoints: 0.16, 1.0, 0.3, 1.0)
            ctx.allowsImplicitAnimation = true
            panel.animator().setFrame(frame, display: true)
            if !sideChanged, let lFrame = lyricsTargetFrame {
                lyricsPanel.animator().setFrame(lFrame, display: true)
            }
        }, completionHandler: {
            self.isResizingPanel = false
            self.isUpdatingLyricsFrame = false
            if self.panel.isVisible && self.musicController.showLyrics && self.musicController.isLyricsMagnetic {
                if !(self.panel.childWindows?.contains(self.lyricsPanel) ?? false) {
                    self.panel.addChildWindow(self.lyricsPanel, ordered: .above)
                }
                self.updateLyricsPanelPosition(animate: false, forceSnap: true)
            }
        })

        if !syncLyrics {
            resizeStandaloneLyricsPanel(for: style, playlistExpanded: playlistExpanded, animate: true)
        }
    }

    private func handleMediaHotkey(_ event: NSEvent) -> Bool {
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        if flags == .command && event.charactersIgnoringModifiers == "," {
            openPreferences()
            return true
        }
        if flags == [.command, .shift] {
            if event.keyCode == 124 { musicController.nextTrack(); return true }
            else if event.keyCode == 123 { musicController.previousTrack(); return true }
            else if event.keyCode == 49 { musicController.togglePlayPause(); return true }
        }
        return false
    }

    // MARK: - Status Menu Actions

    @objc func openPreferencesAction() {
        openPreferences()
    }

    @objc func menuTogglePlayPause() {
        musicController.togglePlayPause()
    }

    @objc func menuNextTrack() {
        musicController.nextTrack()
    }

    @objc func menuPrevTrack() {
        musicController.previousTrack()
    }

    @objc func menuChangeLayout(_ sender: NSMenuItem) {
        if let style = sender.representedObject as? PlayerStyle {
            musicController.playerStyle = style
        }
    }

    @objc func menuChangeSource(_ sender: NSMenuItem) {
        if let source = sender.representedObject as? String {
            musicController.targetPlayer = source
        }
    }

    @objc func menuToggleLyrics() {
        musicController.showLyrics.toggle()
    }

    @objc func menuTogglePin() {
        musicController.isPinned.toggle()
    }

    @objc func menuQuit() {
        NSApplication.shared.terminate(nil)
    }

    func buildStatusContextMenu() -> NSMenu {
        let menu = NSMenu()

        let settingsItem = NSMenuItem(title: "Settings...", action: #selector(openPreferencesAction), keyEquivalent: ",")
        settingsItem.target = self
        menu.addItem(settingsItem)

        menu.addItem(NSMenuItem.separator())

        let nowPlayingTitle = musicController.isPlaying ? "Now Playing: \(musicController.trackName)" : "Playback Paused"
        let nowPlayingItem = NSMenuItem(title: nowPlayingTitle, action: nil, keyEquivalent: "")
        nowPlayingItem.isEnabled = false
        menu.addItem(nowPlayingItem)

        let playItem = NSMenuItem(title: musicController.isPlaying ? "Pause" : "Play", action: #selector(menuTogglePlayPause), keyEquivalent: " ")
        playItem.target = self
        menu.addItem(playItem)

        let nextItem = NSMenuItem(title: "Next Track", action: #selector(menuNextTrack), keyEquivalent: "")
        nextItem.target = self
        menu.addItem(nextItem)

        let prevItem = NSMenuItem(title: "Previous Track", action: #selector(menuPrevTrack), keyEquivalent: "")
        prevItem.target = self
        menu.addItem(prevItem)

        menu.addItem(NSMenuItem.separator())

        let layoutMenu = NSMenu()
        for style in PlayerStyle.allCases {
            let item = NSMenuItem(title: style.displayName, action: #selector(menuChangeLayout(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = style
            item.state = (musicController.playerStyle == style) ? .on : .off
            layoutMenu.addItem(item)
        }
        let layoutItem = NSMenuItem(title: "Layout", action: nil, keyEquivalent: "")
        layoutItem.submenu = layoutMenu
        menu.addItem(layoutItem)

        let sourceMenu = NSMenu()
        for (label, val) in [("Auto Detect", "Auto"), ("Apple Music", "Music"), ("Spotify", "Spotify")] {
            let item = NSMenuItem(title: label, action: #selector(menuChangeSource(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = val
            item.state = (musicController.targetPlayer == val) ? .on : .off
            sourceMenu.addItem(item)
        }
        let sourceItem = NSMenuItem(title: "Audio Source", action: nil, keyEquivalent: "")
        sourceItem.submenu = sourceMenu
        menu.addItem(sourceItem)

        menu.addItem(NSMenuItem.separator())

        let lyricsItem = NSMenuItem(title: musicController.showLyrics ? "Hide Lyrics" : "Show Lyrics", action: #selector(menuToggleLyrics), keyEquivalent: "l")
        lyricsItem.target = self
        menu.addItem(lyricsItem)

        let pinItem = NSMenuItem(title: musicController.isPinned ? "Unpin from Desktop" : "Pin to Desktop", action: #selector(menuTogglePin), keyEquivalent: "")
        pinItem.target = self
        menu.addItem(pinItem)

        menu.addItem(NSMenuItem.separator())

        let quitItem = NSMenuItem(title: "Quit Musi", action: #selector(menuQuit), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        return menu
    }

    func showStatusContextMenu() {
        let menu = buildStatusContextMenu()
        statusItem.popUpMenu(menu)
    }

    func openPreferences() {
        hideMainPanel()
        if preferencesController == nil || preferencesController?.window == nil {
            preferencesController = PreferencesWindowController(musicController: self.musicController)
        }
        if let window = self.preferencesController?.window {
            window.center()
            window.makeKeyAndOrderFront(nil)
        } else {
            self.preferencesController?.showWindow(nil)
        }
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationWillTerminate(_ notification: Notification) {
        if let m = eventMonitor { NSEvent.removeMonitor(m) }
        cancellables.removeAll()
    }
}
