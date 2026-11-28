import SwiftUI

// ─────────────────────────────────────────────────────────────
// MARK: Snapshot & UI Control Visibility Environment Key
// ─────────────────────────────────────────────────────────────

private struct ForceControlsVisibleKey: EnvironmentKey {
    static let defaultValue: Bool = false
}

private struct IsSnapshotModeKey: EnvironmentKey {
    static let defaultValue: Bool = false
}

private struct HeaderToolsVisibleKey: PreferenceKey {
    static var defaultValue: Bool = false
    static func reduce(value: inout Bool, nextValue: () -> Bool) {
        value = value || nextValue()
    }
}

extension EnvironmentValues {
    var forceControlsVisible: Bool {
        get { self[ForceControlsVisibleKey.self] }
        set { self[ForceControlsVisibleKey.self] = newValue }
    }
    
    var isSnapshotMode: Bool {
        get { self[IsSnapshotModeKey.self] }
        set { self[IsSnapshotModeKey.self] = newValue }
    }
}

// ─────────────────────────────────────────────────────────────
// MARK: Root Player Router
// ─────────────────────────────────────────────────────────────

struct PlayerView: View {
    @EnvironmentObject var music: MusicController
    @State private var isHeaderToolsVisible = false

    private var statusPillTopPadding: CGFloat {
        switch music.playerStyle {
        case .standard:
            return isHeaderToolsVisible ? 58 : 16
        case .mini:
            return isHeaderToolsVisible ? 42 : 8
        case .compact:
            return isHeaderToolsVisible ? 48 : 14
        }
    }

    var body: some View {
        ZStack(alignment: .top) {
            Group {
                switch music.playerStyle {
                case .standard:
                    StandardPlayerView()
                        .transition(.liquid)
                case .mini:
                    MiniPlayerView()
                        .transition(.liquid)
                case .compact:
                    CompactPlayerView()
                        .transition(.liquid)
                }
            }
            .onPreferenceChange(HeaderToolsVisibleKey.self) { visible in
                isHeaderToolsVisible = visible
            }
            
            VStack(spacing: 8) {
                FloatingVolumeHUD()
                    .zIndex(100)
                
                VStack(spacing: 8) {
                    if let msg = music.playbackToastMessage {
                        ToastView(icon: music.playbackToastIcon, iconColor: .white, message: msg)
                            .transition(.move(edge: .top).combined(with: .opacity).combined(with: .scale(scale: 0.95)))
                            .shadow(color: .black.opacity(0.25), radius: 12, x: 0, y: 6)
                    }
                    
                    if music.playerStyle == .compact {
                        if let trackMsg = music.trackToastMessage {
                            ToastView(icon: "music.note", iconColor: .white, message: trackMsg)
                                .transition(.move(edge: .top).combined(with: .opacity).combined(with: .scale(scale: 0.95)))
                                .shadow(color: .black.opacity(0.25), radius: 12, x: 0, y: 6)
                        }
                    }
                    
                    if let pl = music.lastPlayedPlaylist {
                        ToastView(icon: "play.circle.fill", iconColor: .green, message: "Playing \(pl)")
                            .transition(.move(edge: .top).combined(with: .opacity).combined(with: .scale(scale: 0.95)))
                            .shadow(color: .black.opacity(0.25), radius: 12, x: 0, y: 6)
                    }
                    
                    if music.playPlaylistFailed {
                        ToastView(icon: "exclamationmark.circle.fill", iconColor: .orange, message: "Couldn't play playlist")
                            .transition(.move(edge: .top).combined(with: .opacity).combined(with: .scale(scale: 0.95)))
                            .shadow(color: .black.opacity(0.25), radius: 12, x: 0, y: 6)
                    }
                }
                .allowsHitTesting(false)
                .zIndex(10)
            }
            .padding(.top, statusPillTopPadding)
            .padding(.trailing, (music.playerStyle == .mini && music.showPlaybackControls && isHeaderToolsVisible) ? 140 : 0)
            .animation(.spring(response: 0.28, dampingFraction: 0.82), value: isHeaderToolsVisible)
            .zIndex(999)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .opacity(music.isPinned ? music.pinnedOpacity : 1.0)
        .animation(.easeInOut(duration: 0.3), value: music.isPinned)
        .animation(.timingCurve(0.16, 1.0, 0.3, 1.0, duration: 0.5), value: music.playerStyle)
        .preferredColorScheme(.dark)
        .contextMenu {
            Button("Settings...") {
                (NSApp.delegate as? AppDelegate)?.openPreferences()
            }
            Divider()
            Button(music.showPlaybackControls ? "Hide Playback Controls" : "Show Playback Controls") {
                withAnimation(.easeInOut(duration: 0.3)) { music.showPlaybackControls.toggle() }
            }
            Button(music.isPinned ? "Unpin Player" : "Pin Player to Desktop") {
                withAnimation { music.isPinned.toggle() }
            }
            Button(music.isWindowLocked ? "Unlock Window Position" : "Lock Window Position") {
                withAnimation { music.isWindowLocked.toggle() }
            }
            Divider()
            Button("Quit Musi") {
                NSApplication.shared.terminate(nil)
            }
        }
    }
}

// ─────────────────────────────────────────────────────────────
// MARK: Custom Transition: Liquid Glass Morph
// ─────────────────────────────────────────────────────────────

struct LiquidGlassTransition: ViewModifier {
    let isInactive: Bool
    func body(content: Content) -> some View {
        content
            .blur(radius: isInactive ? 16 : 0)
            .scaleEffect(isInactive ? 0.9 : 1.0)
            .opacity(isInactive ? 0 : 1)
    }
}

extension AnyTransition {
    static var liquid: AnyTransition {
        .modifier(
            active: LiquidGlassTransition(isInactive: true),
            identity: LiquidGlassTransition(isInactive: false)
        )
    }
}

// ─────────────────────────────────────────────────────────────
// MARK: Form Factor 1: Standard (Immersive Minimalist)
// ─────────────────────────────────────────────────────────────

struct StandardPlayerView: View {
    @EnvironmentObject var music: MusicController
    @Environment(\.isSnapshotMode) private var isSnapshotMode
    @Environment(\.forceControlsVisible) private var forceControlsVisible
    @State private var isHoveringApp = false
    @State private var cursorLocation: CGPoint? = nil
    @State private var isHoveringHeader = false

    var body: some View {
        let isHeaderVisible = forceControlsVisible || (isHoveringApp && ((cursorLocation.map { $0.y < 95 } ?? false) || isHoveringHeader))
        let showTransport = music.showPlaybackControls && (!isSnapshotMode || forceControlsVisible)

        // Use flexible Color.black base + overlay(alignment: .top) so outer card corners
        // and border follow the live NSWindow height smoothly at every animation frame.
        Color.black
            .overlay(alignment: .top) {
                ZStack(alignment: .top) {
                    // Top 570pt Hero Artwork Layer (stays anchored so opening playlist never zooms/crops cover art)
                    Group {
                        if isSnapshotMode {
                            if let img = music.albumArt {
                                Image(nsImage: img)
                                    .resizable()
                                    .aspectRatio(contentMode: .fill)
                                    .frame(width: 360, height: 570, alignment: .top)
                                    .clipped()
                            } else {
                                PlaceholderArtBackground()
                                    .frame(width: 360, height: 570)
                            }
                        } else {
                            ZStack {
                                if let img = music.albumArt {
                                    Image(nsImage: img)
                                        .resizable()
                                        .aspectRatio(contentMode: .fill)
                                        .id("standardAlbumArt")
                                } else {
                                    PlaceholderArtBackground()
                                        .id("placeholder")
                                }
                            }
                            .transition(.asymmetric(
                                insertion: .move(edge: music.isPlaying ? .trailing : .leading).combined(with: .opacity),
                                removal: .move(edge: music.isPlaying ? .leading : .trailing).combined(with: .opacity)
                            ))
                            .animation(.easeInOut(duration: 0.6), value: music.albumArt)
                            .frame(width: 360, height: 570, alignment: .top)
                            .clipped()
                            .overlay(
                                TrackpadSwipeDetector(
                                    onSwipeLeft: { music.nextTrack() },
                                    onSwipeRight: { music.previousTrack() },
                                    onScrollY: { delta in music.adjustVolume(delta: delta) }
                                )
                            )
                            .onTapGesture {
                                music.togglePlayPause()
                            }
                        }
                    }

                    // Scrim gradients over the 570pt artwork area, blending seamlessly into Color.black at y=570
                    VStack(spacing: 0) {
                        LinearGradient(colors: [.black.opacity(0.5), .clear], startPoint: .top, endPoint: .bottom)
                            .frame(height: 80)
                        
                        Spacer(minLength: 0)
                        
                        LinearGradient(
                            colors: [.clear, .black.opacity(0.42), .black.opacity(0.88), .black],
                            startPoint: .top, endPoint: .bottom
                        )
                        .frame(height: 360)
                    }
                    .frame(width: 360, height: 570)
                    .allowsHitTesting(false)

                    // Expanded Playlist Drawer (emerges smoothly below PlayPlaylistButtonOnly without pushing upper UI)
                    if music.playlistExpanded {
                        PlaylistListView()
                            .frame(height: 153)
                            .padding(.horizontal, 24)
                            .padding(.top, 558)
                            .transition(.opacity.combined(with: .offset(y: -10)))
                    }

                    // Fixed 570pt Upper Player Chrome (title, scrubber, transport, and playlist toggle never jump)
                    VStack(spacing: 0) {
                        HeaderBar(isVisible: isHeaderVisible)
                            .onHover { isHoveringHeader = $0 }
                        
                        Spacer(minLength: 0)
                        
                        StandardTrackInfoView()
                            .padding(.horizontal, 24)
                            .padding(.bottom, 14)
                        
                        ScrubberView()
                            .padding(.horizontal, 24)
                        
                        if showTransport {
                            TransportControls()
                                .padding(.top, 16)
                                .transition(.opacity.combined(with: .scale(scale: 0.92)))
                        }
                        
                        PlayPlaylistButtonOnly()
                            .padding(.horizontal, 24)
                            .padding(.top, showTransport ? 22 : 16)
                            .padding(.bottom, 24)
                    }
                    .frame(width: 360, height: 570)
                }
                .frame(width: 360, alignment: .top)
            }
            .frame(width: 360)
            .frame(height: isSnapshotMode ? (music.playlistExpanded ? 735 : 570) : nil)
            .frame(maxHeight: isSnapshotMode ? nil : .infinity)
            .environment(\.colorScheme, .dark)
            .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [.white.opacity(0.25), .white.opacity(0.05), .clear],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            )
            .animation(isSnapshotMode ? nil : .easeInOut(duration: 0.25), value: showTransport)
            .animation(isSnapshotMode ? nil : .timingCurve(0.16, 1.0, 0.3, 1.0, duration: 0.45), value: music.playlistExpanded)
            .onContinuousHover { phase in
                switch phase {
                case .active(let location):
                    isHoveringApp = true
                    cursorLocation = location
                case .ended:
                    isHoveringApp = false
                    cursorLocation = nil
                }
            }
            .onHover { hovering in
                isHoveringApp = hovering
                if !hovering { cursorLocation = nil }
            }
    }
}

// ─────────────────────────────────────────────────────────────
// MARK: Form Factor 2: Mini (Immersive Horizontal)
// ─────────────────────────────────────────────────────────────

struct MiniPlayerView: View {
    @EnvironmentObject var music: MusicController
    @Environment(\.isSnapshotMode) private var isSnapshotMode
    @Environment(\.forceControlsVisible) private var forceControlsVisible
    @AppStorage("closeHidesPanel") private var closeHidesPanel = true
    @State private var isHoveringIcons = false
    @State private var isHoveringApp = false
    @State private var cursorLocation: CGPoint? = nil

    var body: some View {
        let isHeaderVisible = forceControlsVisible || (isHoveringApp && ((cursorLocation.map { $0.x > 290 && $0.y < 60 } ?? false) || isHoveringIcons))
        let showTransport = music.showPlaybackControls && (!isSnapshotMode || forceControlsVisible)

        ZStack {
            
            if isSnapshotMode {
                if let img = music.albumArt {
                    Image(nsImage: img)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: 500, height: 140)
                        .clipped()
                } else {
                    PlaceholderArtBackground()
                        .frame(width: 500, height: 140)
                }
            } else {
                ZStack {
                    if let img = music.albumArt {
                        Image(nsImage: img)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .id("miniAlbumArt")
                    } else {
                        PlaceholderArtBackground()
                            .id("placeholder")
                    }
                }
                .transition(.asymmetric(
                    insertion: .move(edge: music.isPlaying ? .trailing : .leading).combined(with: .opacity),
                    removal: .move(edge: music.isPlaying ? .leading : .trailing).combined(with: .opacity)
                ))
                .animation(.easeInOut(duration: 0.6), value: music.albumArt)
                .frame(width: 500, height: 140)
                .clipped()
                .overlay(
                    TrackpadSwipeDetector(
                        onSwipeLeft: { music.nextTrack() },
                        onSwipeRight: { music.previousTrack() },
                        onScrollY: { delta in music.adjustVolume(delta: delta) }
                    )
                )
                .onTapGesture {
                    music.togglePlayPause()
                }
            }
            
            LinearGradient(
                colors: [.black.opacity(0.3), .black.opacity(0.8)],
                startPoint: .top, endPoint: .bottom
            )
            .allowsHitTesting(false)
            
            HStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 0) {
                    MiniTrackInfoView()
                        .padding(.trailing, (isHeaderVisible && !showTransport) ? 182 : 0)
                        .animation(isSnapshotMode ? nil : .easeInOut(duration: 0.2), value: isHeaderVisible)
                    
                    Spacer()
                    ScrubberView().padding(.bottom, 2)
                }
                .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
                .padding(.trailing, showTransport ? 18 : 0)
                
                if showTransport {
                    TransportControls()
                        .scaleEffect(0.82)
                        .frame(width: 174, height: 38)
                        .offset(y: isHeaderVisible ? 12 : 0)
                        .animation(isSnapshotMode ? nil : .easeInOut(duration: 0.22), value: isHeaderVisible)
                        .transition(.opacity.combined(with: .scale(scale: 0.82)))
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(.horizontal, 24)
            .padding(.vertical, 22)

            // Top-right window manipulation tools overlay (prevents title truncation and overlaps)
            VStack(spacing: 0) {
                HStack(spacing: 0) {
                    Spacer(minLength: 0)
                    HStack(spacing: 12) {
                        MiniUtilityButton(icon: "gearshape.fill", isActive: false) {
                            (NSApp.delegate as? AppDelegate)?.openPreferences()
                        }
                        
                        MiniUtilityButton(
                            icon: music.sleepTimerRemaining != nil ? "moon.zzz.fill" : "moon.zzz",
                            isActive: music.sleepTimerRemaining != nil
                        ) {
                            withAnimation(.easeInOut(duration: 0.3)) { music.cycleSleepTimer() }
                        }
                        
                        MiniUtilityButton(icon: music.showLyrics ? "quote.bubble.fill" : "quote.bubble", isActive: music.showLyrics) {
                            withAnimation(.easeInOut(duration: 0.3)) { music.showLyrics.toggle() }
                        }
                        
                        MiniUtilityButton(icon: music.isPinned ? "pin.fill" : "pin", isActive: music.isPinned) {
                            withAnimation(.easeInOut) { music.isPinned.toggle() }
                        }
                        MiniUtilityButton(icon: closeHidesPanel ? "xmark" : "power", isActive: false) {
                            if closeHidesPanel {
                                (NSApp.delegate as? AppDelegate)?.hideMainPanel()
                            } else {
                                NSApplication.shared.terminate(nil)
                            }
                        }
                    }
                    .opacity(isHeaderVisible ? 1.0 : 0.0)
                    .scaleEffect(isHeaderVisible ? 1.0 : 0.94)
                    .allowsHitTesting(isHeaderVisible)
                    .animation(.easeInOut(duration: 0.22), value: isHeaderVisible)
                    .padding(12)
                    .background(Color.white.opacity(0.0001))
                    .onHover { isHoveringIcons = $0 }
                }
                .padding(.top, 2)
                .padding(.trailing, 2)
                Spacer(minLength: 0)
            }
            .preference(key: HeaderToolsVisibleKey.self, value: isHeaderVisible)
        }
        .frame(width: 500, height: 140)
        .environment(\.colorScheme, .dark)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(.white.opacity(0.15), lineWidth: 1))
        .animation(isSnapshotMode ? nil : .easeInOut(duration: 0.25), value: showTransport)
        .onContinuousHover { phase in
            switch phase {
            case .active(let location):
                isHoveringApp = true
                cursorLocation = location
            case .ended:
                isHoveringApp = false
                cursorLocation = nil
            }
        }
        .onHover { hovering in
            isHoveringApp = hovering
            if !hovering { cursorLocation = nil }
        }
    }
}

// ─────────────────────────────────────────────────────────────
// MARK: Form Factor 3: Compact (Fixed 260x260)
// ─────────────────────────────────────────────────────────────

struct CompactPlayerView: View {
    @EnvironmentObject var music: MusicController
    @Environment(\.isSnapshotMode) private var isSnapshotMode
    @Environment(\.forceControlsVisible) private var forceControlsVisible
    @AppStorage("closeHidesPanel") private var closeHidesPanel = true
    @State private var isHovering = false
    @State private var isHoveringIcons = false
    @State private var cursorLocation: CGPoint? = nil
    
    var body: some View {
        let isHeaderVisible = forceControlsVisible || (isHovering && ((cursorLocation.map { $0.y < 80 } ?? false) || isHoveringIcons))
        let showTransport = music.showPlaybackControls && (!isSnapshotMode || forceControlsVisible)

        ZStack {
            
            if isSnapshotMode {
                if let img = music.albumArt {
                    Image(nsImage: img)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: 260, height: 260)
                        .clipped()
                } else {
                    PlaceholderArt()
                        .frame(width: 260, height: 260)
                }
            } else {
                ZStack {
                    if let img = music.albumArt {
                        Image(nsImage: img)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .id("compactAlbumArt")
                    } else {
                        PlaceholderArt()
                            .id("placeholder")
                    }
                }
                .transition(.asymmetric(
                    insertion: .move(edge: music.isPlaying ? .trailing : .leading).combined(with: .opacity),
                    removal: .move(edge: music.isPlaying ? .leading : .trailing).combined(with: .opacity)
                ))
                .animation(.easeInOut(duration: 0.6), value: music.albumArt)
                .frame(width: 260, height: 260)
                .clipped()
                .overlay(
                    TrackpadSwipeDetector(
                        onSwipeLeft: { music.nextTrack() },
                        onSwipeRight: { music.previousTrack() },
                        onScrollY: { delta in music.adjustVolume(delta: delta) }
                    )
                )
                .onTapGesture {
                    music.togglePlayPause()
                }
            }
            
            ZStack {
                if isSnapshotMode {
                    LinearGradient(
                        colors: [.clear, .black.opacity(0.35), .black.opacity(0.75)],
                        startPoint: .center,
                        endPoint: .bottom
                    )
                    .allowsHitTesting(false)
                } else {
                    Color.black.opacity(0.55)
                        .allowsHitTesting(false)
                }
                
                VStack(spacing: 0) {
                    HStack(spacing: 0) {
                        Spacer(minLength: 0)
                        
                        HStack(spacing: 6) {
                            CompactUtilityButton(icon: "gearshape.fill", isActive: false) {
                                (NSApp.delegate as? AppDelegate)?.openPreferences()
                            }

                            CompactUtilityButton(
                                icon: music.sleepTimerRemaining != nil ? "moon.zzz.fill" : "moon.zzz",
                                isActive: music.sleepTimerRemaining != nil
                            ) {
                                withAnimation(.easeInOut(duration: 0.3)) { music.cycleSleepTimer() }
                            }
                            
                            CompactUtilityButton(icon: music.showLyrics ? "quote.bubble.fill" : "quote.bubble", isActive: music.showLyrics) {
                                withAnimation(.easeInOut(duration: 0.3)) { music.showLyrics.toggle() }
                            }
                            
                            CompactUtilityButton(icon: music.isPinned ? "pin.fill" : "pin", isActive: music.isPinned) {
                                withAnimation { music.isPinned.toggle() }
                            }
                            CompactUtilityButton(icon: closeHidesPanel ? "xmark" : "power", isActive: false) {
                                if closeHidesPanel {
                                    (NSApp.delegate as? AppDelegate)?.hideMainPanel()
                                } else {
                                    NSApplication.shared.terminate(nil)
                                }
                            }
                        }
                        .opacity(isHeaderVisible ? 1.0 : 0.0)
                        .scaleEffect(isHeaderVisible ? 1.0 : 0.94)
                        .allowsHitTesting(isHeaderVisible)
                        .animation(.easeInOut(duration: 0.22), value: isHeaderVisible)
                        .padding(12)
                        .background(Color.white.opacity(0.0001))
                        .onHover { isHoveringIcons = $0 }
                    }
                    .preference(key: HeaderToolsVisibleKey.self, value: (isHovering || (isSnapshotMode && forceControlsVisible)) && isHeaderVisible)
                    
                    Spacer()
                    
                    VStack(spacing: 16) {
                        ScrubberView().padding(.horizontal, 24)
                        
                        if showTransport {
                            TransportControls()
                                .scaleEffect(0.85)
                                .frame(height: 40)
                                .transition(.opacity.combined(with: .scale(scale: 0.85)))
                        }
                    }.padding(.bottom, showTransport ? 24 : 18)
                }
            }
            .opacity((isHovering || music.isScrubbing || isSnapshotMode) ? 1 : 0)
            .animation(isSnapshotMode ? nil : .easeInOut(duration: 0.2), value: isHovering || music.isScrubbing)
        }
        .frame(width: 260, height: 260)
        .environment(\.colorScheme, .dark)
        .contentShape(Rectangle())
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(.white.opacity(0.15), lineWidth: 1))
        .animation(isSnapshotMode ? nil : .easeInOut(duration: 0.25), value: showTransport)
        .onContinuousHover { phase in
            switch phase {
            case .active(let location):
                isHovering = true
                cursorLocation = location
            case .ended:
                isHovering = false
                cursorLocation = nil
            }
        }
        .onHover { hovering in
            isHovering = hovering
            if !hovering { cursorLocation = nil }
        }
    }
}

// ─────────────────────────────────────────────────────────────
// MARK: PRO-GRADE: Standalone Lyrics Window
// ─────────────────────────────────────────────────────────────

struct LyricsWindowView: View {
    @EnvironmentObject var music: MusicController
    @Environment(\.isSnapshotMode) private var isSnapshotMode
    @State private var isHovering = false
    @State private var cursorLocation: CGPoint? = nil

    var body: some View {
        ZStack(alignment: .top) {
            Rectangle()
                .fill(.ultraThinMaterial)
                .environment(\.colorScheme, .dark)
            
            Color.black.opacity(0.3)
            
            if isSnapshotMode {
                GeometryReader { geo in
                    let h = geo.size.height
                    let spacing: CGFloat = h < 300 ? 12 : (h < 450 ? 16 : 18)
                    let fontSize: CGFloat = h < 300 ? 19 : 24
                    
                    VStack(alignment: .leading, spacing: spacing) {
                        Spacer()
                        if let lyrics = music.lyrics, !lyrics.isEmpty {
                            let activeIdx = music.activeLyricIndex ?? 0
                            let range: Range<Int> = {
                                if h < 300 {
                                    return max(0, activeIdx - 1)..<min(lyrics.count, activeIdx + 2)
                                } else if h < 450 {
                                    return max(0, activeIdx - 2)..<min(lyrics.count, activeIdx + 3)
                                } else {
                                    return 0..<lyrics.count
                                }
                            }()
                            
                            ForEach(Array(lyrics[range].enumerated()), id: \.element.id) { subIdx, line in
                                let realIndex = range.lowerBound + subIdx
                                let isActive = activeIdx == realIndex
                                let isStatic = line.time == -1
                                let highlighted = isActive || isStatic
                                
                                let scale: CGFloat = highlighted ? 1.0 : 0.86
                                let opacity: Double = highlighted ? 1.0 : 0.40
                                let blurRad: CGFloat = highlighted ? 0 : 1.2
                                
                                if line.text.trimmingCharacters(in: .whitespaces).isEmpty {
                                    Spacer().frame(height: 10)
                                } else {
                                    Text(line.text)
                                        .font(.system(size: fontSize, weight: .bold, design: .rounded))
                                        .foregroundStyle(Color.white)
                                        .opacity(opacity)
                                        .blur(radius: blurRad)
                                        .scaleEffect(scale, anchor: .leading)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .padding(.horizontal, 22)
                                        .id(realIndex)
                                }
                            }
                        }
                        Spacer()
                    }
                    .frame(width: geo.size.width, height: geo.size.height)
                }
            } else {
                GeometryReader { geo in
                    let h = geo.size.height
                    let isCompact = h < 300
                    let isMini = h >= 300 && h < 450
                    let fontSize: CGFloat = isCompact ? 19 : (isMini ? 21 : 24)
                    let spacing: CGFloat = isCompact ? 12 : (isMini ? 15 : 18)
                    let hPadding: CGFloat = isCompact ? 20 : 24
                    let edgeSpacer: CGFloat = isCompact ? 95 : (isMini ? 125 : 160)

                    ScrollViewReader { proxy in
                        ScrollView(showsIndicators: false) {
                            if music.isFetchingLyrics {
                                ProgressView()
                                    .scaleEffect(0.8)
                                    .frame(width: geo.size.width, height: h)
                            } else if let lyrics = music.lyrics, !lyrics.isEmpty {
                                VStack(alignment: .leading, spacing: spacing) {
                                    Spacer().frame(height: edgeSpacer)
                                    
                                    ForEach(Array(lyrics.enumerated()), id: \.element.id) { index, line in
                                        let isActive = music.activeLyricIndex == index
                                        let isStatic = line.time == -1
                                        let highlighted = isActive || isStatic
                                        
                                        let scale: CGFloat = highlighted ? 1.0 : 0.82
                                        let opacity: Double = highlighted ? 1.0 : 0.25
                                        let blurRad: CGFloat = highlighted ? 0 : 2.5
                                        
                                        if line.text.trimmingCharacters(in: .whitespaces).isEmpty {
                                            Spacer().frame(height: 14)
                                        } else {
                                            Text(line.text)
                                                .font(.system(size: fontSize, weight: .bold, design: .rounded))
                                                .foregroundStyle(Color.white)
                                                .opacity(opacity)
                                                .blur(radius: blurRad)
                                                .scaleEffect(scale, anchor: .leading)
                                                .frame(maxWidth: .infinity, alignment: .leading)
                                                .padding(.horizontal, hPadding)
                                                .id(index)
                                                .onTapGesture {
                                                    if !isStatic { music.seek(to: line.time) }
                                                }
                                        }
                                    }
                                    
                                    Spacer().frame(height: edgeSpacer)
                                }
                                .animation(.spring(response: 0.5, dampingFraction: 0.75, blendDuration: 0), value: music.activeLyricIndex)
                            } else {
                                VStack(spacing: 12) {
                                    Image(systemName: "text.quote")
                                        .font(.system(size: 24))
                                        .foregroundStyle(.white.opacity(0.4))
                                    Text("No lyrics available")
                                        .font(.system(size: 13, weight: .medium, design: .rounded))
                                        .foregroundStyle(.white.opacity(0.4))
                                }
                                .frame(width: geo.size.width, height: h)
                            }
                        }
                        .onChange(of: music.activeLyricIndex) { newIndex in
                            if let index = newIndex, index >= 0 {
                                withAnimation(.spring(response: 0.8, dampingFraction: 0.85)) {
                                    proxy.scrollTo(index, anchor: .center)
                                }
                            } else if let lyrics = music.lyrics, !lyrics.isEmpty {
                                withAnimation(.spring(response: 0.8, dampingFraction: 0.85)) {
                                    proxy.scrollTo(0, anchor: .center)
                                }
                            }
                        }
                        .onChange(of: h) { _ in
                            if let index = music.activeLyricIndex, index >= 0 {
                                withAnimation(.easeInOut(duration: 0.25)) {
                                    proxy.scrollTo(index, anchor: .center)
                                }
                            }
                        }
                        .onAppear {
                            if let index = music.activeLyricIndex, index >= 0 {
                                proxy.scrollTo(index, anchor: .center)
                            }
                        }
                    }
                }
            }
            
            LyricsHeaderBar(isHovered: isHovering, cursorLocation: cursorLocation)
        }
        .contentShape(Rectangle())
        .onContinuousHover { phase in
            switch phase {
            case .active(let location):
                isHovering = true
                cursorLocation = location
            case .ended:
                isHovering = false
                cursorLocation = nil
            }
        }
        .onHover { hovering in
            isHovering = hovering
            if !hovering { cursorLocation = nil }
        }
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .strokeBorder(Color.white.opacity(0.15), lineWidth: 1)
        )
        .opacity(music.isLyricsPinned ? music.pinnedOpacity : 1.0)
        .animation(.easeInOut(duration: 0.3), value: music.isLyricsPinned)
    }
}

// ─────────────────────────────────────────────────────────────
// MARK: Extracted Utility Buttons & Headers
// ─────────────────────────────────────────────────────────────

struct LyricsHeaderBar: View {
    @EnvironmentObject var music: MusicController
    @Environment(\.forceControlsVisible) private var forceControlsVisible
    var isHovered: Bool = false
    var cursorLocation: CGPoint? = nil
    @State private var isHoveringIcons = false

    var body: some View {
        let isProximity = cursorLocation.map { $0.y < 90 } ?? false
        let showButtons = forceControlsVisible || (isHovered && (isProximity || isHoveringIcons))

        HStack {
            Spacer()
            HStack(spacing: 12) {
                StandardUtilityButton(
                    icon: "arrow.clockwise",
                    isActive: music.isFetchingLyrics,
                    helpText: "Reload Lyrics"
                ) {
                    music.fetchLyrics(track: music.trackName, artist: music.artistName, duration: music.duration)
                }

                StandardUtilityButton(
                    icon: music.isLyricsWindowLocked ? "lock.fill" : "lock.open",
                    isActive: music.isLyricsWindowLocked,
                    helpText: music.isLyricsWindowLocked ? "Unlock Lyrics Window" : "Lock Lyrics Window Position"
                ) {
                    withAnimation(.easeInOut(duration: 0.15)) { music.isLyricsWindowLocked.toggle() }
                }
                
                StandardUtilityButton(
                    icon: "link",
                    isActive: music.isLyricsMagnetic,
                    helpText: music.isLyricsMagnetic ? "Unlink from Player" : "Magnetically Link to Player"
                ) {
                    withAnimation(.easeInOut(duration: 0.15)) { music.isLyricsMagnetic.toggle() }
                }
                
                StandardUtilityButton(icon: music.isLyricsPinned ? "pin.fill" : "pin", isActive: music.isLyricsPinned, helpText: music.isLyricsPinned ? "Unpin Lyrics" : "Pin Lyrics") {
                    withAnimation(.easeInOut(duration: 0.15)) { music.isLyricsPinned.toggle() }
                }
                
                StandardUtilityButton(icon: "xmark", isActive: false, helpText: "Close Lyrics") {
                    withAnimation(.easeInOut(duration: 0.3)) { music.showLyrics = false }
                }
            }
            .opacity(showButtons ? 1.0 : 0.0)
            .scaleEffect(showButtons ? 1.0 : 0.94)
            .allowsHitTesting(showButtons)
            .animation(.easeInOut(duration: 0.22), value: showButtons)
            .padding(10)
            .background(Color.white.opacity(0.0001))
            .onHover { isHoveringIcons = $0 }
        }
        .padding(.trailing, 10)
        .padding(.top, 8)
    }
}

struct StandardUtilityButton: View {
    let icon: String
    let isActive: Bool
    let helpText: String
    let action: () -> Void

    var body: some View {
        LiquidGlassCircleButton(
            icon: icon,
            size: 26,
            iconSize: 12,
            weight: icon == "power" || icon == "xmark" ? .bold : .medium,
            isActive: isActive,
            activeTint: .purple,
            isMain: false,
            helpText: helpText,
            action: action
        )
    }
}

struct MiniUtilityButton: View {
    let icon: String
    let isActive: Bool
    let action: () -> Void
    
    var body: some View {
        LiquidGlassCircleButton(
            icon: icon,
            size: 24,
            iconSize: 11,
            weight: icon == "power" || icon == "xmark" ? .bold : .medium,
            isActive: isActive,
            activeTint: .purple,
            isMain: false,
            helpText: nil,
            action: action
        )
    }
}

struct CompactUtilityButton: View {
    let icon: String
    let isActive: Bool
    let action: () -> Void
    
    var body: some View {
        LiquidGlassCircleButton(
            icon: icon,
            size: 26,
            iconSize: 12,
            weight: icon == "power" || icon == "xmark" ? .bold : .semibold,
            isActive: isActive,
            activeTint: .purple,
            isMain: false,
            helpText: nil,
            action: action
        )
    }
}

// ─────────────────────────────────────────────────────────────
// MARK: Shared Reused Components
// ─────────────────────────────────────────────────────────────

struct HeaderBar: View {
    @EnvironmentObject var music: MusicController
    @AppStorage("closeHidesPanel") private var closeHidesPanel = true
    var isVisible: Bool = false
    @State private var isHoveringIcons = false

    var body: some View {
        let showButtons = isVisible || isHoveringIcons

        HStack(spacing: 8) {
            HStack(spacing: 3.5) {
                ForEach(0..<3) { i in NowPlayingDot(index: i, isActive: music.isPlaying) }
            }
            .allowsHitTesting(false)
            .padding(.leading, 4)
            .opacity(music.isPlaying ? 1.0 : (showButtons ? 0.6 : 0.0))
            .animation(.easeInOut(duration: 0.2), value: showButtons)
            
            Spacer()
            
            HStack(spacing: 12) {
                StandardUtilityButton(
                    icon: "gearshape.fill",
                    isActive: false,
                    helpText: "Settings (⌘,)"
                ) {
                    (NSApp.delegate as? AppDelegate)?.openPreferences()
                }

                StandardUtilityButton(
                    icon: music.sleepTimerRemaining != nil ? "moon.zzz.fill" : "moon.zzz",
                    isActive: music.sleepTimerRemaining != nil,
                    helpText: music.sleepTimerRemaining != nil ? "Sleep Timer: \(music.sleepTimerRemaining! / 60)m left. Click to change." : "Set Sleep Timer"
                ) {
                    withAnimation(.easeInOut(duration: 0.3)) { music.cycleSleepTimer() }
                }
                
                StandardUtilityButton(icon: music.showLyrics ? "quote.bubble.fill" : "quote.bubble", isActive: music.showLyrics, helpText: "Show Lyrics") {
                    withAnimation(.easeInOut(duration: 0.3)) { music.showLyrics.toggle() }
                }
                
                StandardUtilityButton(icon: music.isPinned ? "pin.fill" : "pin", isActive: music.isPinned, helpText: music.isPinned ? "Unpin window" : "Pin window to desktop") {
                    withAnimation(.easeInOut(duration: 0.15)) { music.isPinned.toggle() }
                }
                
                StandardUtilityButton(icon: closeHidesPanel ? "xmark" : "power", isActive: false, helpText: closeHidesPanel ? "Hide Musi" : "Quit Musi") {
                    if closeHidesPanel {
                        (NSApp.delegate as? AppDelegate)?.hideMainPanel()
                    } else {
                        NSApplication.shared.terminate(nil)
                    }
                }
            }
            .opacity(showButtons ? 1.0 : 0.0)
            .scaleEffect(showButtons ? 1.0 : 0.94)
            .allowsHitTesting(showButtons)
            .animation(.easeInOut(duration: 0.22), value: showButtons)
            .padding(10)
            .background(Color.white.opacity(0.0001))
            .onHover { isHoveringIcons = $0 }
        }
        .padding(.leading, 20)
        .padding(.trailing, 10)
        .padding(.top, 8)
        .padding(.bottom, 2)
        .preference(key: HeaderToolsVisibleKey.self, value: showButtons)
    }
}

struct NowPlayingDot: View {
    let index: Int
    let isActive: Bool
    
    @State private var isAnimating = false
    
    private var peakHeight: CGFloat { [12, 16, 10][index % 3] }
    private var animDuration: Double { [0.32, 0.24, 0.38][index % 3] }
    
    var body: some View {
        Capsule()
            .fill(.white.opacity(0.9))
            .shadow(color: .black.opacity(0.4), radius: 2, x: 0, y: 1)
            .frame(width: 3.5, height: isAnimating ? peakHeight : 4)
            .animation(
                isActive
                    ? Animation.easeInOut(duration: animDuration)
                        .repeatForever(autoreverses: true)
                    : Animation.easeOut(duration: 0.2),
                value: isAnimating
            )
            .onChange(of: isActive) { active in
                isAnimating = active
            }
            .onAppear {
                isAnimating = isActive
            }
    }
}

struct PlaceholderArt: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hue: 0.72, saturation: 0.6, brightness: 0.35), Color(hue: 0.58, saturation: 0.7, brightness: 0.25)], startPoint: .topLeading, endPoint: .bottomTrailing)
            VStack(spacing: 8) {
                Image(systemName: "music.note.tv").font(.system(size: 52, weight: .thin)).foregroundStyle(.white.opacity(0.25))
                Text("Nothing Playing").font(.system(size: 13, weight: .medium, design: .rounded)).foregroundStyle(.white.opacity(0.2))
            }
        }
    }
}

struct TransportControls: View {
    @EnvironmentObject var music: MusicController
    
    var body: some View {
        let isStandard = music.playerStyle == .standard
        let spacing: CGFloat = isStandard ? 20 : 10
        let shufRepSize: CGFloat = isStandard ? 14 : 12
        let circleSize: CGFloat = isStandard ? 30 : 26
        
        HStack(spacing: spacing) {
            
            // Shuffle
            LiquidGlassCircleButton(
                icon: "shuffle",
                size: circleSize,
                iconSize: shufRepSize,
                weight: .semibold,
                isActive: music.isShuffleEnabled,
                activeTint: .purple,
                helpText: "Shuffle"
            ) {
                music.toggleShuffle()
            }
            
            TransportButton(
                icon: "backward.fill",
                size: isStandard ? 20 : 16,
                circleSize: isStandard ? 44 : 36
            ) {
                music.previousTrack()
            }
            
            TransportButton(
                icon: music.isPlaying ? "pause.fill" : "play.fill",
                size: isStandard ? 26 : 22,
                circleSize: isStandard ? 58 : 46,
                isMain: true
            ) {
                music.togglePlayPause()
            }
            
            TransportButton(
                icon: "forward.fill",
                size: isStandard ? 20 : 16,
                circleSize: isStandard ? 44 : 36
            ) {
                music.nextTrack()
            }
            
            // Repeat
            LiquidGlassCircleButton(
                icon: music.repeatMode == "one" ? "repeat.1" : "repeat",
                size: circleSize,
                iconSize: shufRepSize,
                weight: .semibold,
                isActive: music.repeatMode != "off",
                activeTint: .purple,
                helpText: "Repeat: \(music.repeatMode.capitalized)"
            ) {
                music.toggleRepeat()
            }
        }
    }
}

struct TransportButton: View {
    let icon: String
    let size: CGFloat
    let circleSize: CGFloat
    var isMain: Bool = false
    let action: () -> Void
    
    @State private var isHovered = false
    @State private var pressed = false
    
    var body: some View {
        Button(action: action) {
            ZStack {
                LiquidGlassCircleBackground(
                    isActive: isMain,
                    isHovered: isHovered,
                    isPressed: pressed,
                    isMain: isMain,
                    tint: nil
                )
                
                Image(systemName: icon)
                    .font(.system(size: size, weight: .bold))
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.4), radius: 2, x: 0, y: 1)
            }
            .frame(width: circleSize, height: circleSize)
            .scaleEffect(pressed ? 0.92 : (isHovered ? 1.05 : 1.0))
            .animation(.spring(response: 0.24, dampingFraction: 0.65), value: pressed)
            .animation(.spring(response: 0.26, dampingFraction: 0.75), value: isHovered)
        }
        .buttonStyle(.plain)
        .contentShape(Circle())
        .onHover { isHovered = $0 }
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in pressed = true }
                .onEnded { _ in pressed = false }
        )
    }
}

// ─────────────────────────────────────────────────────────────
// MARK: Play Playlist Dropdown Panel
// ─────────────────────────────────────────────────────────────

struct PlayPlaylistButtonOnly: View {
    @EnvironmentObject var music: MusicController
    @State private var isHovered = false
    @State private var isPressed = false
    
    var body: some View {
        let isSpotify = music.resolvedPlayer == "Spotify"
        
        Button {
            withAnimation(.timingCurve(0.16, 1.0, 0.3, 1.0, duration: 0.45)) {
                music.playlistExpanded.toggle()
            }
            if music.playlistExpanded && !isSpotify {
                music.refreshPlaylists()
            }
        } label: {
            HStack(spacing: 10) {
                Image(systemName: isSpotify ? "lock.fill" : "music.note.list")
                    .font(.system(size: 13))
                    .foregroundStyle(.white.opacity(isSpotify ? 0.4 : 0.8))
                    .frame(width: 20)
                
                Text(isSpotify ? "Playlists Locked" : "Play Playlist")
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(isSpotify ? 0.6 : 1.0))
                
                Spacer()
                
                Image(systemName: "chevron.down")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white.opacity(isSpotify ? 0.3 : 0.6))
                    .rotationEffect(.degrees(music.playlistExpanded && !isSpotify ? 180 : 0))
                    .animation(.timingCurve(0.16, 1.0, 0.3, 1.0, duration: 0.45), value: music.playlistExpanded)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .frame(maxWidth: .infinity)
            .background(GlassPill(isHovered: isHovered, isPressed: isPressed))
            .clipShape(Capsule())
            .contentShape(Capsule())
            .scaleEffect(isPressed ? 0.96 : (isHovered ? 1.02 : 1.0))
            .animation(.spring(response: 0.24, dampingFraction: 0.65), value: isPressed)
            .animation(.spring(response: 0.26, dampingFraction: 0.75), value: isHovered)
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in isPressed = true }
                .onEnded { _ in isPressed = false }
        )
    }
}

struct PlaylistListView: View {
    @EnvironmentObject var music: MusicController
    @Environment(\.isSnapshotMode) private var isSnapshotMode

    private var playlistItemsStack: some View {
        VStack(spacing: 0) {
            ForEach(Array(music.playlists.enumerated()), id: \.element) { idx, pl in
                PlaylistRow(name: pl) { music.playPlaylist(pl) }
                
                if idx < music.playlists.count - 1 {
                    Divider()
                        .background(.white.opacity(0.1))
                        .padding(.leading, 44)
                        .padding(.trailing, 14)
                        .padding(.vertical, 2)
                }
            }
        }
        .padding(.vertical, 8)
    }
    
    var body: some View {
        Group {
            if music.resolvedPlayer == "Spotify" {
                VStack(spacing: 10) {
                    ZStack {
                        Circle()
                            .fill(.white.opacity(0.08))
                            .frame(width: 40, height: 40)
                        Image(systemName: "lock.fill")
                            .font(.system(size: 15))
                            .foregroundStyle(.white.opacity(0.55))
                    }
                    
                    VStack(spacing: 3) {
                        Text("Playlists Locked")
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.9))
                        
                        Text("Spotify restricts third-party apps\nfrom reading your library.")
                            .font(.system(size: 11, weight: .medium, design: .rounded))
                            .foregroundStyle(.white.opacity(0.5))
                            .multilineTextAlignment(.center)
                            .lineSpacing(2)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                
            } else if music.playlists.isEmpty {
                VStack(spacing: 8) {
                    if music.isFetchingPlaylists {
                        ProgressView().scaleEffect(0.75)
                        Text("Loading playlists…")
                    } else {
                        Image(systemName: "music.note.list")
                            .font(.system(size: 18))
                            .foregroundStyle(.white.opacity(0.35))
                        Text("No playlists found")
                    }
                }
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundStyle(.white.opacity(0.55))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if isSnapshotMode {
                Color.clear
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .overlay(alignment: .top) {
                        playlistItemsStack
                    }
            } else {
                ScrollView(showsIndicators: false) {
                    playlistItemsStack
                }
            }
        }
        .background(
            LiquidGlassCardBackground(cornerRadius: 20)
        )
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

struct PlaylistRow: View {
    let name: String
    let action: () -> Void
    @State private var hovered = false
    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: "music.note.list")
                    .font(.system(size: 13))
                    .foregroundStyle(.white.opacity(0.6))
                    .frame(width: 20)
                Text(name)
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.9))
                    .lineLimit(1)
                Spacer()
                Image(systemName: "play.circle.fill")
                    .font(.system(size: 13))
                    .foregroundStyle(.white.opacity(hovered ? 0.85 : 0.35))
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
            .background(hovered ? Color.white.opacity(0.12) : Color.clear)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 6)
        .padding(.vertical, 1)
        .onHover { hovered = $0 }
        .animation(.easeInOut(duration: 0.12), value: hovered)
    }
}

struct ToastView: View {
    let icon: String
    let iconColor: Color
    let message: String
    var body: some View {
        HStack(spacing: 7) {
            Image(systemName: icon).foregroundStyle(iconColor).font(.system(size: 14))
            Text(message).font(.system(size: 12.5, weight: .medium, design: .rounded)).foregroundStyle(.white.opacity(0.9)).lineLimit(1)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(
            LiquidGlassCapsuleBackground(isActive: false, isHovered: false, isPressed: false, tint: nil)
        )
    }
}

struct GlassPill: View {
    var isHovered: Bool = false
    var isPressed: Bool = false
    
    var body: some View {
        LiquidGlassCapsuleBackground(
            isActive: false,
            isHovered: isHovered,
            isPressed: isPressed,
            tint: nil
        )
    }
}

struct LiquidGlassSlider: View {
    @Binding var value: Double
    var range: ClosedRange<Double>
    var onEditingChanged: ((Bool) -> Void)? = nil
    var height: CGFloat
    
    @State private var isDragging: Bool = false

    var body: some View {
        GeometryReader { geo in
            let span = range.upperBound - range.lowerBound
            let percent = span > 0 ? max(0, min(1, (value - range.lowerBound) / span)) : 0
            let fillWidth = max(0, geo.size.width * percent)
            
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(.ultraThinMaterial)
                    .environment(\.colorScheme, .dark)
                
                Capsule()
                    .fill(Color.white.opacity(0.95))
                    .frame(width: fillWidth)
                    .animation(isDragging ? nil : .interactiveSpring(response: 0.1, dampingFraction: 1.0), value: fillWidth)
            }
            .clipShape(Capsule())
            .overlay(
                Capsule().strokeBorder(.white.opacity(0.15), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.3), radius: 4, x: 0, y: 2)
            .overlay(
                SliderDragOverlay(
                    value: $value,
                    range: range,
                    isDragging: $isDragging,
                    onEditingChanged: onEditingChanged
                )
                .frame(height: max(height, 24))
            )
        }
        .frame(height: height)
    }
}

struct FloatingVolumeHUD: View {
    @EnvironmentObject var music: MusicController

    var body: some View {
        if music.showVolumeIndicator {
            HStack(spacing: 12) {
                Image(systemName: "speaker.fill")
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.8))
                
                LiquidGlassSlider(
                    value: Binding(
                        get: { music.volume },
                        set: {
                            music.setVolume(to: $0)
                            music.triggerVolumeHUD()
                        }
                    ),
                    range: 0...100,
                    height: 12
                )
                
                Image(systemName: "speaker.wave.3.fill")
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.8))
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(
                Capsule()
                    .fill(.ultraThinMaterial)
                    .environment(\.colorScheme, .dark)
            )
            .overlay(
                Capsule()
                    .strokeBorder(Color.white.opacity(0.15), lineWidth: 0.5)
            )
            .frame(width: 220)
            .transition(.move(edge: .top).combined(with: .opacity).combined(with: .scale(scale: 0.95)))
            .shadow(color: .black.opacity(0.25), radius: 12, x: 0, y: 6)
        }
    }
}

struct StandardTrackInfoView: View {
    @EnvironmentObject var music: MusicController

    var body: some View {
        VStack(alignment: .center, spacing: 4) {
            Text(music.trackName)
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .lineLimit(1)
                .shadow(color: .black.opacity(0.5), radius: 4, x: 0, y: 2)
            
            Text(music.artistName.isEmpty ? "—" : music.artistName)
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .foregroundStyle(.white.opacity(0.75))
                .lineLimit(1)
                .shadow(color: .black.opacity(0.5), radius: 4, x: 0, y: 2)
        }
        .frame(maxWidth: .infinity, alignment: .center)
        .multilineTextAlignment(.center)
    }
}

struct MiniTrackInfoView: View {
    @EnvironmentObject var music: MusicController

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(music.trackName)
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
                .truncationMode(.tail)
                .shadow(color: .black.opacity(0.5), radius: 4, x: 0, y: 2)
                .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
            
            Text(music.artistName.isEmpty ? "—" : music.artistName)
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .foregroundStyle(.white.opacity(0.75))
                .lineLimit(1)
                .minimumScaleFactor(0.9)
                .truncationMode(.tail)
                .shadow(color: .black.opacity(0.5), radius: 4, x: 0, y: 2)
                .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
        }
        .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
    }
}

struct PlaceholderArtBackground: View {
    var body: some View {
        ZStack {
            Color(white: 0.08)
            Image(systemName: "music.note")
                .font(.system(size: 80, weight: .thin))
                .foregroundStyle(.white.opacity(0.05))
        }
    }
}

struct ScrubberView: View {
    @EnvironmentObject var music: MusicController

    private func format(_ t: Double) -> String {
        let s = Int(t)
        return String(format: "%d:%02d", s / 60, s % 60)
    }

    var body: some View {
        VStack(spacing: 8) {
            LiquidGlassSlider(
                value: Binding(
                    get: { music.currentTime },
                    set: { music.currentTime = $0 }
                ),
                range: 0...max(music.duration, 1),
                onEditingChanged: { editing in
                    music.isScrubbing = editing
                    if !editing { music.seek(to: music.currentTime) }
                },
                height: 10
            )
            
            HStack {
                Text(format(music.currentTime))
                Spacer()
                Text(format(music.duration))
            }
            .font(.system(size: 11.5, weight: .semibold, design: .rounded))
            .monospacedDigit()
            .foregroundStyle(.white.opacity(0.75))
            .shadow(color: .black.opacity(0.4), radius: 2, x: 0, y: 1)
        }
    }
}

/// Handles mouse down/drag/up directly in AppKit so `isMovableByWindowBackground`
/// never drags the panel while scrubbing or adjusting the volume slider.
struct SliderDragOverlay: NSViewRepresentable {
    @Binding var value: Double
    var range: ClosedRange<Double>
    @Binding var isDragging: Bool
    var onEditingChanged: ((Bool) -> Void)?

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeNSView(context: Context) -> SliderDragNSView {
        let view = SliderDragNSView()
        view.onDragChanged = { fraction, started, ended in
            context.coordinator.handleDrag(fraction: fraction, started: started, ended: ended)
        }
        view.onCancel = {
            context.coordinator.cancelDrag()
        }
        return view
    }

    func updateNSView(_ nsView: SliderDragNSView, context: Context) {
        context.coordinator.parent = self
        nsView.onDragChanged = { fraction, started, ended in
            context.coordinator.handleDrag(fraction: fraction, started: started, ended: ended)
        }
        nsView.onCancel = {
            context.coordinator.cancelDrag()
        }
    }

    final class Coordinator {
        var parent: SliderDragOverlay

        init(_ parent: SliderDragOverlay) {
            self.parent = parent
        }

        func handleDrag(fraction: CGFloat, started: Bool, ended: Bool) {
            if started && !parent.isDragging {
                parent.isDragging = true
                parent.onEditingChanged?(true)
            }
            let span = parent.range.upperBound - parent.range.lowerBound
            if span > 0 {
                parent.value = parent.range.lowerBound + Double(fraction) * span
            }
            if ended {
                parent.isDragging = false
                parent.onEditingChanged?(false)
            }
        }

        func cancelDrag() {
            guard parent.isDragging else { return }
            parent.isDragging = false
            parent.onEditingChanged?(false)
        }
    }
}

final class SliderDragNSView: NSView {
    var onDragChanged: ((CGFloat, Bool, Bool) -> Void)?
    var onCancel: (() -> Void)?
    private var isTracking = false

    override var mouseDownCanMoveWindow: Bool { false }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func mouseDown(with event: NSEvent) {
        guard bounds.width > 0 else { return }
        isTracking = true
        onDragChanged?(fraction(for: event), true, false)
    }

    override func mouseDragged(with event: NSEvent) {
        guard isTracking else { return }
        onDragChanged?(fraction(for: event), false, false)
    }

    override func mouseUp(with event: NSEvent) {
        guard isTracking else { return }
        isTracking = false
        onDragChanged?(fraction(for: event), false, true)
    }

    override func viewWillMove(toWindow newWindow: NSWindow?) {
        super.viewWillMove(toWindow: newWindow)
        if newWindow == nil && isTracking {
            isTracking = false
            onCancel?()
        }
    }

    private func fraction(for event: NSEvent) -> CGFloat {
        guard bounds.width > 0 else { return 0 }
        let localX = convert(event.locationInWindow, from: nil).x
        return max(0, min(1, localX / bounds.width))
    }
}

struct TrackpadSwipeDetector: NSViewRepresentable {
    let onSwipeLeft: () -> Void
    let onSwipeRight: () -> Void
    let onScrollY: (CGFloat) -> Void
    
    func makeNSView(context: Context) -> TrackpadScrollTracker {
        let view = TrackpadScrollTracker()
        view.onSwipeLeft = onSwipeLeft
        view.onSwipeRight = onSwipeRight
        view.onScrollY = onScrollY
        return view
    }
    
    func updateNSView(_ nsView: TrackpadScrollTracker, context: Context) {
        nsView.onSwipeLeft = onSwipeLeft
        nsView.onSwipeRight = onSwipeRight
        nsView.onScrollY = onScrollY
    }
}

class TrackpadScrollTracker: NSView {
    enum ScrollAxis { case none, horizontal, vertical }
    
    var onSwipeLeft: (() -> Void)?
    var onSwipeRight: (() -> Void)?
    var onScrollY: ((CGFloat) -> Void)?
    
    private var accumulatedX: CGFloat = 0
    private let swipeThreshold: CGFloat = 40.0
    private var hasTriggered: Bool = false
    private var currentAxis: ScrollAxis = .none
    
    override func scrollWheel(with event: NSEvent) {
        if event.phase == .began || event.phase == .mayBegin {
            accumulatedX = 0
            hasTriggered = false
            currentAxis = .none
        }
        
        if currentAxis == .none {
            if abs(event.scrollingDeltaX) > abs(event.scrollingDeltaY) {
                currentAxis = .horizontal
            } else if abs(event.scrollingDeltaY) > abs(event.scrollingDeltaX) {
                currentAxis = .vertical
            }
        }
        
        if currentAxis == .horizontal {
            guard !hasTriggered else {
                if event.phase == .ended || event.phase == .cancelled {
                    accumulatedX = 0
                    hasTriggered = false
                    currentAxis = .none
                }
                return
            }
            
            accumulatedX += event.scrollingDeltaX
            if accumulatedX < -swipeThreshold {
                onSwipeLeft?()
                hasTriggered = true
            } else if accumulatedX > swipeThreshold {
                onSwipeRight?()
                hasTriggered = true
            }
            
        } else if currentAxis == .vertical {
            onScrollY?(event.scrollingDeltaY)
        }
        
        if event.phase == .ended || event.phase == .cancelled {
            accumulatedX = 0
            hasTriggered = false
            currentAxis = .none
        }
    }
}
