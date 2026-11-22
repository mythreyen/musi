import SwiftUI
import Carbon
import Combine

// ─────────────────────────────────────────────────────────────
// MARK: - Settings Tab & Appearance Enums
// ─────────────────────────────────────────────────────────────

enum SettingsTab: String, CaseIterable, Identifiable {
    case general = "General"
    case appearance = "Appearance"
    case shortcuts = "Shortcuts"
    case about = "About"
    
    var id: String { rawValue }
    
    var iconName: String {
        switch self {
        case .general: return "slider.horizontal.3"
        case .appearance: return "paintpalette.fill"
        case .shortcuts: return "keyboard.fill"
        case .about: return "info.circle.fill"
        }
    }
}

enum SettingsAppearanceMode: String, CaseIterable, Identifiable {
    case dark = "Dark"
    case light = "Light"
    case system = "System"
    
    var id: String { rawValue }
    
    var iconName: String {
        switch self {
        case .dark: return "moon.fill"
        case .light: return "sun.max.fill"
        case .system: return "circle.righthalf.filled"
        }
    }
    
    var subtitle: String {
        switch self {
        case .dark: return "Obsidian Dark"
        case .light: return "Luminous Light"
        case .system: return "Match macOS"
        }
    }
}

// ─────────────────────────────────────────────────────────────
// MARK: - High-Performance Settings View Model
// ─────────────────────────────────────────────────────────────

/// Decoupled view model that insulates Settings from high-frequency playback updates (like scrubber progress ticks)
class SettingsViewModel: ObservableObject {
    @Published var isPlaying: Bool = false
    @Published var resolvedPlayer: String = "Spotify"
    
    @Published var targetPlayer: String {
        didSet {
            UserDefaults.standard.set(targetPlayer, forKey: "targetPlayer")
            musicController?.targetPlayer = targetPlayer
        }
    }
    
    @Published var closeHidesPanel: Bool {
        didSet { UserDefaults.standard.set(closeHidesPanel, forKey: "closeHidesPanel") }
    }
    
    @Published var isLyricsMagnetic: Bool {
        didSet {
            UserDefaults.standard.set(isLyricsMagnetic, forKey: "isLyricsMagnetic")
            musicController?.isLyricsMagnetic = isLyricsMagnetic
        }
    }
    
    @Published var isWindowLocked: Bool {
        didSet {
            UserDefaults.standard.set(isWindowLocked, forKey: "isWindowLocked")
            musicController?.isWindowLocked = isWindowLocked
        }
    }
    
    @Published var isLyricsWindowLocked: Bool {
        didSet {
            UserDefaults.standard.set(isLyricsWindowLocked, forKey: "isLyricsWindowLocked")
            musicController?.isLyricsWindowLocked = isLyricsWindowLocked
        }
    }
    
    @Published var showPlaybackControls: Bool {
        didSet {
            UserDefaults.standard.set(showPlaybackControls, forKey: "showPlaybackControls")
            musicController?.showPlaybackControls = showPlaybackControls
        }
    }
    
    @Published var playerStyle: PlayerStyle {
        didSet {
            UserDefaults.standard.set(playerStyle.rawValue, forKey: "playerStyle")
            musicController?.playerStyle = playerStyle
        }
    }
    
    @Published var useAlbumColor: Bool {
        didSet { UserDefaults.standard.set(useAlbumColor, forKey: "useAlbumColor") }
    }
    
    @Published var pinnedOpacity: Double {
        didSet {
            UserDefaults.standard.set(pinnedOpacity, forKey: "pinnedOpacity")
            musicController?.pinnedOpacity = pinnedOpacity
        }
    }
    
    @Published var settingsAppearance: String {
        didSet { UserDefaults.standard.set(settingsAppearance, forKey: "settingsAppearance") }
    }
    
    private weak var musicController: MusicController?
    private var cancellables = Set<AnyCancellable>()
    
    init(musicController: MusicController? = nil) {
        self.musicController = musicController
        
        let defaults = UserDefaults.standard
        self.targetPlayer = defaults.string(forKey: "targetPlayer") ?? "Auto"
        self.closeHidesPanel = defaults.object(forKey: "closeHidesPanel") as? Bool ?? true
        self.isLyricsMagnetic = defaults.object(forKey: "isLyricsMagnetic") as? Bool ?? true
        self.isWindowLocked = defaults.bool(forKey: "isWindowLocked")
        self.isLyricsWindowLocked = defaults.bool(forKey: "isLyricsWindowLocked")
        self.showPlaybackControls = defaults.object(forKey: "showPlaybackControls") as? Bool ?? true
        self.playerStyle = PlayerStyle(rawValue: defaults.integer(forKey: "playerStyle")) ?? .standard
        self.useAlbumColor = defaults.object(forKey: "useAlbumColor") as? Bool ?? true
        self.pinnedOpacity = defaults.object(forKey: "pinnedOpacity") as? Double ?? 1.0
        self.settingsAppearance = defaults.string(forKey: "settingsAppearance") ?? SettingsAppearanceMode.dark.rawValue
        
        if let mc = musicController {
            self.isPlaying = mc.isPlaying
            self.resolvedPlayer = mc.resolvedPlayer
            
            mc.$isPlaying
                .removeDuplicates()
                .receive(on: RunLoop.main)
                .sink { [weak self] in self?.isPlaying = $0 }
                .store(in: &cancellables)
                
            mc.$resolvedPlayer
                .removeDuplicates()
                .receive(on: RunLoop.main)
                .sink { [weak self] in self?.resolvedPlayer = $0 }
                .store(in: &cancellables)
        }
    }
}

// ─────────────────────────────────────────────────────────────
// MARK: - Settings Theme Palette & Context
// ─────────────────────────────────────────────────────────────

struct SettingsThemePalette {
    let isLight: Bool
    
    var primaryText: Color { isLight ? Color(red: 0.10, green: 0.10, blue: 0.14) : .white }
    var secondaryText: Color { isLight ? Color.black.opacity(0.60) : .white.opacity(0.55) }
    var tertiaryText: Color { isLight ? Color.black.opacity(0.40) : .white.opacity(0.35) }
    var sectionTitle: Color { isLight ? Color.black.opacity(0.50) : .white.opacity(0.45) }
    
    var sectionBackground: Color { isLight ? Color.white.opacity(0.68) : Color.white.opacity(0.06) }
    var sectionBorderStart: Color { isLight ? Color.white.opacity(0.95) : Color.white.opacity(0.20) }
    var sectionBorderEnd: Color { isLight ? Color.black.opacity(0.08) : Color.white.opacity(0.06) }
    
    var divider: Color { isLight ? Color.black.opacity(0.08) : Color.white.opacity(0.08) }
    var statusBarBackground: Color { isLight ? Color.white.opacity(0.65) : Color.black.opacity(0.20) }
    var statusBarBorder: Color { isLight ? Color.black.opacity(0.06) : Color.white.opacity(0.08) }
    
    var tabBarBackground: Color { isLight ? Color.black.opacity(0.05) : Color.white.opacity(0.06) }
    var tabBarBorder: Color { isLight ? Color.black.opacity(0.08) : Color.white.opacity(0.12) }
    
    var codeBadgeBackground: Color { isLight ? Color.black.opacity(0.07) : Color.white.opacity(0.12) }
    var codeBadgeBorder: Color { isLight ? Color.black.opacity(0.12) : Color.white.opacity(0.20) }
    var codeBadgeText: Color { isLight ? Color(red: 0.10, green: 0.10, blue: 0.14) : .white }
}

private struct SettingsThemeKey: EnvironmentKey {
    static let defaultValue = SettingsThemePalette(isLight: false)
}

extension EnvironmentValues {
    var settingsTheme: SettingsThemePalette {
        get { self[SettingsThemeKey.self] }
        set { self[SettingsThemeKey.self] = newValue }
    }
}

// ─────────────────────────────────────────────────────────────
// MARK: - Native High-Performance Tactile Button Style
// ─────────────────────────────────────────────────────────────

struct TactileScaleButtonStyle: ButtonStyle {
    var scale: CGFloat = 0.97
    
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1.0)
            .animation(.spring(response: 0.20, dampingFraction: 0.72), value: configuration.isPressed)
    }
}

// ─────────────────────────────────────────────────────────────
// MARK: - Main Preferences View
// ─────────────────────────────────────────────────────────────

struct PreferencesView: View {
    @ObservedObject var viewModel: SettingsViewModel
    @State private var selectedTab: SettingsTab
    @Namespace private var tabAnimation
    
    @Environment(\.colorScheme) private var systemColorScheme
    
    init(viewModel: SettingsViewModel = SettingsViewModel(), initialTab: SettingsTab = .general) {
        self.viewModel = viewModel
        self._selectedTab = State(initialValue: initialTab)
    }
    
    private var isLight: Bool {
        if viewModel.settingsAppearance == SettingsAppearanceMode.light.rawValue {
            return true
        } else if viewModel.settingsAppearance == SettingsAppearanceMode.dark.rawValue {
            return false
        } else {
            return systemColorScheme == .light
        }
    }
    
    private var theme: SettingsThemePalette {
        SettingsThemePalette(isLight: isLight)
    }

    var body: some View {
        ZStack {
            SettingsLiquidGlassBackground()
            
            VStack(spacing: 0) {
                // Header & Glass Tab Bar
                SettingsHeaderView(
                    selectedTab: $selectedTab,
                    settingsAppearance: $viewModel.settingsAppearance,
                    isLight: isLight,
                    tabAnimation: tabAnimation
                )
                .padding(.horizontal, 24)
                .padding(.top, 24)
                .padding(.bottom, 16)
                
                Divider()
                    .overlay(theme.divider)
                
                // Content Tab Area (Smooth crossfade without layout thrashing)
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 20) {
                        switch selectedTab {
                        case .general:
                            GeneralSettingsTab(viewModel: viewModel)
                        case .appearance:
                            AppearanceSettingsTab(viewModel: viewModel)
                        case .shortcuts:
                            ShortcutsSettingsTab()
                        case .about:
                            AboutSettingsTab()
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 20)
                    .id(selectedTab)
                    .transition(.opacity)
                }
                .animation(.easeInOut(duration: 0.16), value: selectedTab)
                
                Spacer(minLength: 0)
                
                // Bottom Status Bar
                HStack {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(viewModel.isPlaying ? Color.green : theme.tertiaryText)
                            .frame(width: 7, height: 7)
                        Text(viewModel.isPlaying ? "Playing on \(viewModel.resolvedPlayer)" : "Ready • \(viewModel.resolvedPlayer)")
                            .font(.system(size: 11, weight: .medium, design: .rounded))
                            .foregroundStyle(theme.secondaryText)
                    }
                    
                    Spacer()
                    
                    Text("Musi v\(Bundle.main.appVersion)")
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundStyle(theme.tertiaryText)
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
                .background(theme.statusBarBackground)
                .overlay(alignment: .top) {
                    Divider().overlay(theme.statusBarBorder)
                }
            }
        }
        .frame(width: 540, height: 600)
        .clipShape(RoundedRectangle(cornerRadius: 32, style: .continuous))
        .shadow(
            color: Color.black.opacity(isLight ? 0.14 : 0.45),
            radius: isLight ? 18 : 26,
            x: 0,
            y: isLight ? 6 : 12
        )
        .padding(24)
        .environment(\.settingsTheme, theme)
        .preferredColorScheme(isLight ? .light : .dark)
        .onChange(of: isLight) { light in
            updateWindowAppearance(isLight: light)
        }
        .onAppear {
            updateWindowAppearance(isLight: isLight)
        }
    }
    
    private func updateWindowAppearance(isLight: Bool) {
        for window in NSApp.windows where window.title == "Musi Settings" {
            let target = isLight ? NSAppearance(named: .aqua) : NSAppearance(named: .darkAqua)
            if window.appearance?.name != target?.name {
                window.appearance = target
            }
        }
    }
}

// ─────────────────────────────────────────────────────────────
// MARK: - Settings Header & Navigation Bar
// ─────────────────────────────────────────────────────────────

struct SettingsHeaderView: View {
    @Binding var selectedTab: SettingsTab
    @Binding var settingsAppearance: String
    let isLight: Bool
    var tabAnimation: Namespace.ID
    @Environment(\.settingsTheme) private var theme

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                HStack(spacing: 10) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [Color.purple.opacity(0.7), Color.blue.opacity(0.7)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 30, height: 30)
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .strokeBorder(.white.opacity(0.3), lineWidth: 1)
                            )
                        
                        Image(systemName: "music.note")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(.white)
                    }
                    
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Settings")
                            .font(.system(size: 20, weight: .bold, design: .rounded))
                            .foregroundStyle(theme.primaryText)
                        Text("Customize your Musi experience")
                            .font(.system(size: 11, weight: .medium, design: .rounded))
                            .foregroundStyle(theme.secondaryText)
                    }
                }
                
                Spacer()
                
                HStack(spacing: 8) {
                    // Quick Light / Dark Mode Toggle Button
                    LiquidGlassCircleButton(
                        icon: isLight ? "moon.fill" : "sun.max.fill",
                        size: 28,
                        iconSize: 13,
                        weight: .bold,
                        isActive: false,
                        activeTint: .orange,
                        helpText: isLight ? "Switch to Dark Mode" : "Switch to Light Mode"
                    ) {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
                            settingsAppearance = isLight ? SettingsAppearanceMode.dark.rawValue : SettingsAppearanceMode.light.rawValue
                        }
                    }
                    
                    // Close Button
                    LiquidGlassCircleButton(
                        icon: "xmark",
                        size: 28,
                        iconSize: 12,
                        weight: .bold,
                        isActive: false,
                        helpText: "Close Settings"
                    ) {
                        for window in NSApp.windows where window.title == "Musi Settings" {
                            window.close()
                        }
                    }
                }
            }
            
            // Liquid Glass Segmented Tab Bar
            HStack(spacing: 6) {
                ForEach(SettingsTab.allCases) { tab in
                    SettingsTabButton(
                        tab: tab,
                        isSelected: selectedTab == tab,
                        tabAnimation: tabAnimation
                    ) {
                        withAnimation(.spring(response: 0.26, dampingFraction: 0.82)) {
                            selectedTab = tab
                        }
                    }
                }
            }
            .padding(4)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(theme.tabBarBackground)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(theme.tabBarBorder, lineWidth: 1)
            )
        }
    }
}

struct SettingsTabButton: View {
    let tab: SettingsTab
    let isSelected: Bool
    var tabAnimation: Namespace.ID
    let action: () -> Void
    
    @Environment(\.settingsTheme) private var theme
    @State private var isHovered = false
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: tab.iconName)
                    .font(.system(size: 12, weight: .medium))
                Text(tab.rawValue)
                    .font(.system(size: 12, weight: isSelected ? .semibold : .medium, design: .rounded))
            }
            .foregroundStyle(isSelected ? .white : (isHovered ? theme.primaryText : theme.secondaryText))
            .padding(.horizontal, 14)
            .padding(.vertical, 7)
            .background(
                ZStack {
                    if isSelected {
                        LiquidGlassCardBackground(cornerRadius: 10, isActive: true, isHovered: isHovered, tint: .purple)
                            .matchedGeometryEffect(id: "activeTabBadge", in: tabAnimation)
                    } else if isHovered {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(theme.isLight ? Color.black.opacity(0.05) : Color.white.opacity(0.06))
                    }
                }
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(TactileScaleButtonStyle(scale: 0.96))
        .onHover { isHovered = $0 }
    }
}

// ─────────────────────────────────────────────────────────────
// MARK: - Tab 1: General Settings
// ─────────────────────────────────────────────────────────────

struct GeneralSettingsTab: View {
    @ObservedObject var viewModel: SettingsViewModel
    @Environment(\.settingsTheme) private var theme

    var body: some View {
        VStack(spacing: 18) {
            // Audio Source Card
            LiquidGlassSection(title: "MUSIC SERVICE", subtitle: "Select your active music streaming provider") {
                HStack(spacing: 10) {
                    AudioServiceButton(
                        serviceName: "Auto Detect",
                        identifier: "Auto",
                        icon: "sparkles",
                        accentColor: .blue,
                        isSelected: viewModel.targetPlayer == "Auto"
                    ) {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            viewModel.targetPlayer = "Auto"
                        }
                    }

                    AudioServiceButton(
                        serviceName: "Apple Music",
                        identifier: "Music",
                        icon: "music.note.house.fill",
                        accentColor: .pink,
                        isSelected: viewModel.targetPlayer == "Music"
                    ) {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            viewModel.targetPlayer = "Music"
                        }
                    }
                    
                    AudioServiceButton(
                        serviceName: "Spotify",
                        identifier: "Spotify",
                        icon: "waveform.circle.fill",
                        accentColor: .green,
                        isSelected: viewModel.targetPlayer == "Spotify"
                    ) {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            viewModel.targetPlayer = "Spotify"
                        }
                    }
                }
                .padding(14)
            }
            
            // Behavior & Window Actions Card
            LiquidGlassSection(title: "WINDOW BEHAVIOR") {
                VStack(spacing: 0) {
                    LiquidGlassToggleRow(
                        icon: "eye.slash.fill",
                        iconColor: .blue,
                        title: "Close Button Hides Musi",
                        subtitle: "Keeps Musi running smoothly in the menu bar",
                        isOn: $viewModel.closeHidesPanel
                    )
                    
                    Divider().overlay(theme.divider).padding(.leading, 50)
                    
                    LiquidGlassToggleRow(
                        icon: "link",
                        iconColor: .purple,
                        title: "Magnetic Lyrics Docking",
                        subtitle: "Auto-snap lyrics window alongside the main player",
                        isOn: $viewModel.isLyricsMagnetic
                    )
                    
                    Divider().overlay(theme.divider).padding(.leading, 50)
                    
                    LiquidGlassToggleRow(
                        icon: "lock.fill",
                        iconColor: .orange,
                        title: "Lock Player Window Position",
                        subtitle: "Prevent dragging or accidental relocation",
                        isOn: $viewModel.isWindowLocked
                    )
                    
                    Divider().overlay(theme.divider).padding(.leading, 50)
                    
                    LiquidGlassToggleRow(
                        icon: "lock.shield.fill",
                        iconColor: .yellow,
                        title: "Lock Lyrics Window Position",
                        subtitle: "Keep lyrics anchored to its desktop coordinates",
                        isOn: $viewModel.isLyricsWindowLocked
                    )
                }
            }
            
            // Playback Options Card
            LiquidGlassSection(title: "PLAYBACK INTERACTION") {
                VStack(spacing: 0) {
                    LiquidGlassToggleRow(
                        icon: "playpause.fill",
                        iconColor: .cyan,
                        title: "Show Playback Controls",
                        subtitle: "Display rewind, play/pause, and skip transport buttons",
                        isOn: $viewModel.showPlaybackControls
                    )
                }
            }
        }
    }
}

// ─────────────────────────────────────────────────────────────
// MARK: - Tab 2: Appearance Settings
// ─────────────────────────────────────────────────────────────

struct AppearanceSettingsTab: View {
    @ObservedObject var viewModel: SettingsViewModel
    @Environment(\.settingsTheme) private var theme

    var body: some View {
        VStack(spacing: 18) {
            // Settings Theme Mode Picker
            LiquidGlassSection(title: "SETTINGS APPEARANCE", subtitle: "Choose your preferred appearance mode for settings") {
                HStack(spacing: 10) {
                    ForEach(SettingsAppearanceMode.allCases) { mode in
                        SettingsAppearanceCard(
                            mode: mode,
                            isSelected: viewModel.settingsAppearance == mode.rawValue
                        ) {
                            withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                                viewModel.settingsAppearance = mode.rawValue
                            }
                        }
                    }
                }
                .padding(14)
            }
            
            // Form Factor Picker
            LiquidGlassSection(title: "DEFAULT PLAYER FORM FACTOR", subtitle: "Choose your primary player layout") {
                HStack(spacing: 12) {
                    ForEach(PlayerStyle.allCases, id: \.self) { style in
                        LayoutOptionCard(
                            style: style,
                            isSelected: viewModel.playerStyle == style
                        ) {
                            withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                                viewModel.playerStyle = style
                            }
                        }
                    }
                }
                .padding(14)
            }
            
            // Ambient Aesthetic
            LiquidGlassSection(title: "LIQUID GLASS AESTHETICS") {
                VStack(spacing: 0) {
                    LiquidGlassToggleRow(
                        icon: "paintpalette.fill",
                        iconColor: .pink,
                        title: "Dynamic Album Colors",
                        subtitle: "Extract vibrant ambient tinting from active album art",
                        isOn: $viewModel.useAlbumColor
                    )
                    
                    Divider().overlay(theme.divider).padding(.leading, 50)
                    
                    LiquidGlassSliderRow(
                        icon: "square.dashed",
                        iconColor: .teal,
                        title: "Desktop Pinned Opacity",
                        subtitle: "Transparency level when player is pinned to wallpaper",
                        value: $viewModel.pinnedOpacity,
                        range: 0.2...1.0
                    )
                }
            }
        }
    }
}

struct SettingsAppearanceCard: View {
    let mode: SettingsAppearanceMode
    let isSelected: Bool
    let action: () -> Void
    
    @Environment(\.settingsTheme) private var theme
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            ZStack(alignment: .topTrailing) {
                VStack(spacing: 8) {
                    ZStack {
                        Circle()
                            .fill(isSelected ? Color.purple.opacity(0.3) : (theme.isLight ? Color.black.opacity(0.05) : Color.white.opacity(0.08)))
                            .frame(width: 38, height: 38)
                        
                        Image(systemName: mode.iconName)
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(isSelected ? (theme.isLight ? Color.purple : .white) : (theme.isLight ? Color.black.opacity(0.7) : Color.white.opacity(0.7)))
                    }
                    
                    VStack(spacing: 2) {
                        Text(mode.rawValue)
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundStyle(isSelected ? (theme.isLight ? Color.purple : .white) : theme.primaryText)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                        
                        Text(mode.subtitle)
                            .font(.system(size: 10, weight: .medium, design: .rounded))
                            .foregroundStyle(isSelected ? (theme.isLight ? Color.purple.opacity(0.8) : Color.purple.opacity(0.9)) : theme.secondaryText)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .padding(.horizontal, 6)
                
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(isSelected ? Color.purple : (theme.isLight ? Color.black.opacity(0.18) : Color.white.opacity(0.18)))
                    .padding(8)
            }
            .frame(maxWidth: .infinity)
            .background(
                LiquidGlassCardBackground(
                    cornerRadius: 14,
                    isActive: isSelected,
                    isHovered: isHovered,
                    tint: isSelected ? Color.purple : nil
                )
            )
        }
        .buttonStyle(TactileScaleButtonStyle(scale: 0.97))
        .onHover { isHovered = $0 }
    }
}

// ─────────────────────────────────────────────────────────────
// MARK: - Tab 3: Shortcuts & Gestures
// ─────────────────────────────────────────────────────────────

struct ShortcutsSettingsTab: View {
    var body: some View {
        VStack(spacing: 18) {
            // Global Summon Shortcut
            LiquidGlassSection(title: "GLOBAL SHORTCUT", subtitle: "Summon Musi instantly from any desktop or app") {
                GlassHotKeyRecorderRow(
                    icon: "keyboard.fill",
                    title: "Summon Player Window",
                    subtitle: "Default: ⌘ + Shift + M"
                )
            }
            
            // Player Gestures Guide
            LiquidGlassSection(title: "PLAYER TRACKPAD GESTURES") {
                VStack(alignment: .leading, spacing: 12) {
                    GestureGuideRow(
                        icon: "arrow.left.and.right",
                        title: "Swipe on Player Artwork",
                        description: "Swipe left or right across the album art to skip or replay tracks."
                    )
                    
                    Divider().overlay(Color.white.opacity(0.08))
                    
                    GestureGuideRow(
                        icon: "speaker.wave.2.fill",
                        title: "Vertical Scroll on Player",
                        description: "Scroll two fingers up or down anywhere on the player to adjust volume."
                    )
                }
                .padding(14)
            }
            
            // Keyboard Shortcuts Reference
            LiquidGlassSection(title: "MEDIA HOTKEYS REFERENCE") {
                VStack(spacing: 8) {
                    ShortcutBadgeRow(keys: ["⌘", "⇧", "Space"], action: "Play / Pause Toggle")
                    ShortcutBadgeRow(keys: ["⌘", "⇧", "→"], action: "Next Track")
                    ShortcutBadgeRow(keys: ["⌘", "⇧", "←"], action: "Previous Track")
                    ShortcutBadgeRow(keys: ["⌘", ","], action: "Open Settings")
                    ShortcutBadgeRow(keys: ["⌘", "L"], action: "Toggle Lyrics Panel")
                }
                .padding(14)
            }
        }
    }
}

// ─────────────────────────────────────────────────────────────
// MARK: - Tab 4: About Settings
// ─────────────────────────────────────────────────────────────

struct AboutSettingsTab: View {
    @Environment(\.settingsTheme) private var theme

    var body: some View {
        VStack(spacing: 20) {
            VStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [Color.purple.opacity(0.5), Color.clear],
                                center: .center,
                                startRadius: 10,
                                endRadius: 60
                            )
                        )
                        .frame(width: 100, height: 100)
                    
                    if let icon = NSApp.applicationIconImage {
                        Image(nsImage: icon)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: 72, height: 72)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .shadow(color: .black.opacity(theme.isLight ? 0.15 : 0.4), radius: 10, x: 0, y: 5)
                    } else {
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .fill(theme.isLight ? Color.black.opacity(0.06) : .white.opacity(0.12))
                            .frame(width: 72, height: 72)
                            .overlay(
                                RoundedRectangle(cornerRadius: 22, style: .continuous)
                                    .strokeBorder(theme.isLight ? Color.black.opacity(0.15) : .white.opacity(0.3), lineWidth: 1.5)
                            )
                            .shadow(color: .black.opacity(theme.isLight ? 0.15 : 0.4), radius: 10, x: 0, y: 5)
                        
                        Image(systemName: "music.note")
                            .font(.system(size: 32, weight: .bold))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: theme.isLight ? [Color.purple, Color.blue] : [.white, .white.opacity(0.8)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                    }
                }
                
                Text("Musi")
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .foregroundStyle(theme.primaryText)
                
                Text("Version \(Bundle.main.appVersion) (Build \(Bundle.main.appBuild))")
                    .font(.system(size: 12, weight: .medium, design: .monospaced))
                    .foregroundStyle(theme.secondaryText)
                
                Text("Native macOS Liquid Glass Menu Bar Companion for Apple Music & Spotify.")
                    .font(.system(size: 13, weight: .regular, design: .rounded))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(theme.secondaryText)
                    .frame(maxWidth: 380)
            }
            .padding(.top, 10)
            
            LiquidGlassSection(title: "CREDITS & REPOSITORY") {
                VStack(spacing: 12) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Created by")
                                .font(.system(size: 11, weight: .medium, design: .rounded))
                                .foregroundStyle(theme.secondaryText)
                            Text("Mythreyen Sakthivel")
                                .font(.system(size: 14, weight: .semibold, design: .rounded))
                                .foregroundStyle(theme.primaryText)
                        }
                        
                        Spacer()
                        
                        LiquidGlassPillButton(action: {
                            if let url = URL(string: "https://github.com/mythreyen") {
                                NSWorkspace.shared.open(url)
                            }
                        }) {
                            Text("GitHub Profile")
                                .font(.system(size: 12, weight: .medium, design: .rounded))
                                .foregroundStyle(theme.primaryText)
                        }
                    }
                    
                    Divider().overlay(theme.divider)
                    
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Open Source")
                                .font(.system(size: 11, weight: .medium, design: .rounded))
                                .foregroundStyle(theme.secondaryText)
                            Text("mythreyen/musi")
                                .font(.system(size: 14, weight: .semibold, design: .rounded))
                                .foregroundStyle(theme.primaryText)
                        }
                        
                        Spacer()
                        
                        LiquidGlassPillButton(action: {
                            if let url = URL(string: "https://github.com/mythreyen/musi") {
                                NSWorkspace.shared.open(url)
                            }
                        }) {
                            HStack(spacing: 4) {
                                Image(systemName: "arrow.up.right.square")
                                Text("View Repo")
                            }
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundStyle(theme.primaryText)
                        }
                    }
                }
                .padding(14)
            }
        }
    }
}

// ─────────────────────────────────────────────────────────────
// MARK: - Custom Liquid Glass Components
// ─────────────────────────────────────────────────────────────

struct LiquidGlassSection<Content: View>: View {
    let title: String
    var subtitle: String? = nil
    let content: Content
    
    @Environment(\.settingsTheme) private var theme
    
    init(title: String, subtitle: String? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.subtitle = subtitle
        self.content = content()
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(theme.sectionTitle)
                
                if let sub = subtitle {
                    Text(sub)
                        .font(.system(size: 11, weight: .regular, design: .rounded))
                        .foregroundStyle(theme.tertiaryText)
                }
            }
            .padding(.leading, 8)
            
            VStack(spacing: 0) {
                content
            }
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(theme.sectionBackground)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [theme.sectionBorderStart, theme.sectionBorderEnd],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            )
            .shadow(color: theme.isLight ? Color.black.opacity(0.04) : Color.clear, radius: 8, x: 0, y: 3)
        }
    }
}

struct AudioServiceButton: View {
    let serviceName: String
    let identifier: String
    let icon: String
    let accentColor: Color
    let isSelected: Bool
    let action: () -> Void
    
    @Environment(\.settingsTheme) private var theme
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            ZStack(alignment: .topTrailing) {
                VStack(spacing: 8) {
                    ZStack {
                        Circle()
                            .fill(isSelected ? accentColor.opacity(theme.isLight ? 0.22 : 0.3) : (theme.isLight ? Color.black.opacity(0.05) : Color.white.opacity(0.08)))
                            .frame(width: 38, height: 38)
                        
                        Image(systemName: icon)
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(isSelected ? accentColor : (theme.isLight ? Color.black.opacity(0.7) : Color.white.opacity(0.7)))
                    }
                    
                    VStack(spacing: 2) {
                        Text(serviceName)
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundStyle(isSelected ? (theme.isLight ? accentColor : .white) : theme.primaryText)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                        
                        Text(isSelected ? "Active Provider" : "Available")
                            .font(.system(size: 10, weight: .medium, design: .rounded))
                            .foregroundStyle(isSelected ? accentColor : theme.secondaryText)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .padding(.horizontal, 6)
                
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(isSelected ? accentColor : (theme.isLight ? Color.black.opacity(0.18) : Color.white.opacity(0.18)))
                    .padding(8)
            }
            .frame(maxWidth: .infinity)
            .background(
                LiquidGlassCardBackground(
                    cornerRadius: 14,
                    isActive: isSelected,
                    isHovered: isHovered,
                    tint: isSelected ? accentColor : nil
                )
            )
        }
        .buttonStyle(TactileScaleButtonStyle(scale: 0.97))
        .onHover { isHovered = $0 }
    }
}

struct LayoutOptionCard: View {
    let style: PlayerStyle
    let isSelected: Bool
    let action: () -> Void
    
    @Environment(\.settingsTheme) private var theme
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            VStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(isSelected ? (theme.isLight ? Color.purple.opacity(0.2) : .white.opacity(0.2)) : (theme.isLight ? Color.black.opacity(0.05) : .white.opacity(0.06)))
                        .frame(width: 44, height: 44)
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .strokeBorder(isSelected ? (theme.isLight ? Color.purple.opacity(0.4) : .white.opacity(0.4)) : (theme.isLight ? Color.black.opacity(0.1) : .white.opacity(0.1)), lineWidth: 1)
                        )
                    
                    Image(systemName: style.iconName)
                        .font(.system(size: 20))
                        .foregroundStyle(isSelected ? (theme.isLight ? Color.purple : .white) : (theme.isLight ? Color.black.opacity(0.6) : .white.opacity(0.6)))
                }
                
                Text(style.displayName)
                    .font(.system(size: 13, weight: isSelected ? .bold : .medium, design: .rounded))
                    .foregroundStyle(isSelected ? (theme.isLight ? Color.purple : .white) : theme.primaryText)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(
                LiquidGlassCardBackground(
                    cornerRadius: 14,
                    isActive: isSelected,
                    isHovered: isHovered,
                    tint: isSelected ? .purple : nil
                )
            )
        }
        .buttonStyle(TactileScaleButtonStyle(scale: 0.97))
        .onHover { isHovered = $0 }
    }
}

struct LiquidGlassToggleRow: View {
    let icon: String
    var iconColor: Color = .white
    let title: String
    let subtitle: String
    @Binding var isOn: Bool
    
    @Environment(\.settingsTheme) private var theme

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(iconColor.opacity(0.2))
                    .frame(width: 32, height: 32)
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(iconColor)
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(theme.primaryText)
                Text(subtitle)
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(theme.secondaryText)
            }
            
            Spacer()
            
            Toggle("", isOn: $isOn)
                .toggleStyle(SwitchToggleStyle(tint: Color.purple.opacity(0.8)))
                .labelsHidden()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }
}

struct LiquidGlassSliderRow: View {
    let icon: String
    var iconColor: Color = .white
    let title: String
    let subtitle: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    
    @Environment(\.settingsTheme) private var theme

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(iconColor.opacity(0.2))
                    .frame(width: 32, height: 32)
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(iconColor)
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(theme.primaryText)
                Text(subtitle)
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(theme.secondaryText)
            }
            
            Spacer()
            
            HStack(spacing: 8) {
                Slider(value: $value, in: range)
                    .controlSize(.small)
                    .tint(.purple)
                    .frame(width: 90)
                
                Text("\(Int(value * 100))%")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundStyle(theme.secondaryText)
                    .frame(width: 38, alignment: .trailing)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }
}

struct GestureGuideRow: View {
    let icon: String
    let title: String
    let description: String
    
    @Environment(\.settingsTheme) private var theme

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            ZStack {
                Circle()
                    .fill(Color.orange.opacity(0.2))
                    .frame(width: 32, height: 32)
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.orange)
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(theme.primaryText)
                Text(description)
                    .font(.system(size: 11, weight: .regular, design: .rounded))
                    .foregroundStyle(theme.secondaryText)
                    .lineSpacing(2)
            }
        }
    }
}

struct ShortcutBadgeRow: View {
    let keys: [String]
    let action: String
    
    @Environment(\.settingsTheme) private var theme

    var body: some View {
        HStack {
            Text(action)
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundStyle(theme.primaryText)
            
            Spacer()
            
            HStack(spacing: 4) {
                ForEach(keys, id: \.self) { key in
                    Text(key)
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(theme.codeBadgeText)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(theme.codeBadgeBackground)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .strokeBorder(theme.codeBadgeBorder, lineWidth: 1)
                        )
                }
            }
        }
    }
}

// ─────────────────────────────────────────────────────────────
// MARK: - Hotkey Recorder
// ─────────────────────────────────────────────────────────────

struct GlassHotKeyRecorderRow: View {
    let icon: String
    let title: String
    let subtitle: String
    
    @State private var isRecording = false
    @State private var isHovered = false
    @AppStorage("hotkeyCode") private var hotkeyCode = kVK_ANSI_M
    @AppStorage("hotkeyModifiers") private var hotkeyModifiers = (cmdKey | shiftKey)
    @Environment(\.settingsTheme) private var theme
    
    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(Color.purple.opacity(0.2))
                    .frame(width: 32, height: 32)
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.purple)
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(theme.primaryText)
                Text(subtitle)
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(theme.secondaryText)
            }
            
            Spacer()
            
            Button {
                isRecording.toggle()
                if isRecording {
                    HotKeyManager.shared.unregisterCurrentHotKey()
                } else {
                    HotKeyManager.shared.registerSavedHotKey()
                }
            } label: {
                Text(isRecording ? "Press Shortcut..." : currentComboString)
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(
                        LiquidGlassCardBackground(
                            cornerRadius: 8,
                            isActive: isRecording,
                            isHovered: isHovered,
                            tint: isRecording ? Color.red : Color.purple
                        )
                    )
                    .foregroundStyle(isRecording ? .red : (theme.isLight ? Color.purple : .white))
            }
            .buttonStyle(TactileScaleButtonStyle(scale: 0.95))
            .onHover { isHovered = $0 }
            .background(KeyEventResponder(isRecording: $isRecording, onRecord: { code, mods in
                self.hotkeyCode = code
                self.hotkeyModifiers = mods
                self.isRecording = false
                HotKeyManager.shared.registerSavedHotKey()
            }))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }
    
    private var currentComboString: String {
        let modSymbols = HotKeyManager.stringForModifiers(hotkeyModifiers)
        let keySymbol = HotKeyManager.stringForKeyCode(hotkeyCode)
        return modSymbols + keySymbol
    }
}

struct KeyEventResponder: NSViewRepresentable {
    @Binding var isRecording: Bool
    var onRecord: (Int, Int) -> Void

    func makeNSView(context: Context) -> NSView {
        let view = ResponderNSView()
        view.onKeyEvent = { event in
            guard isRecording else { return }
            
            let code = Int(event.keyCode)
            var carbonMods = 0
            
            if event.modifierFlags.contains(.command) { carbonMods |= cmdKey }
            if event.modifierFlags.contains(.shift) { carbonMods |= shiftKey }
            if event.modifierFlags.contains(.option) { carbonMods |= optionKey }
            if event.modifierFlags.contains(.control) { carbonMods |= controlKey }
            
            guard carbonMods != 0 else { return }
            
            if code != 54 && code != 55 && code != 56 && code != 59 && code != 60 && code != 61 && code != 62 {
                onRecord(code, carbonMods)
            }
        }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        if isRecording {
            nsView.window?.makeFirstResponder(nsView)
        }
    }
}

class ResponderNSView: NSView {
    var onKeyEvent: ((NSEvent) -> Void)?
    override var acceptsFirstResponder: Bool { true }
    override func keyDown(with event: NSEvent) {
        onKeyEvent?(event)
    }
}

// ─────────────────────────────────────────────────────────────
// MARK: - Liquid Glass Background for Settings Window
// ─────────────────────────────────────────────────────────────

struct SettingsLiquidGlassBackground: View {
    @Environment(\.settingsTheme) private var theme
    
    var body: some View {
        ZStack {
            // macOS Ultra Thin Translucent Material Substrate
            Rectangle()
                .fill(.ultraThinMaterial)
                .environment(\.colorScheme, theme.isLight ? .light : .dark)
            
            if theme.isLight {
                // Frosted crystalline light glass wash
                LinearGradient(
                    colors: [
                        Color(red: 0.98, green: 0.98, blue: 1.00).opacity(0.85),
                        Color(red: 0.92, green: 0.93, blue: 0.97).opacity(0.92)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                
                // Specular sheen along top edge
                VStack {
                    LinearGradient(
                        colors: [Color.white.opacity(0.75), Color.clear],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(height: 140)
                    Spacer()
                }
                .allowsHitTesting(false)
                
                // Crisp dual-tone specular glass border
                RoundedRectangle(cornerRadius: 32, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [Color.white.opacity(0.95), Color.black.opacity(0.12)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            } else {
                // Obsidian dark glass wash (Clean optical gradient, zero multiply artifacts)
                LinearGradient(
                    colors: [
                        Color(red: 0.10, green: 0.10, blue: 0.14).opacity(0.88),
                        Color(red: 0.05, green: 0.05, blue: 0.08).opacity(0.94)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                
                // Subtle ambient specular sheen along top edge
                VStack {
                    LinearGradient(
                        colors: [.white.opacity(0.18), .clear],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(height: 120)
                    Spacer()
                }
                .allowsHitTesting(false)
                
                // Dual-tone specular glass border
                RoundedRectangle(cornerRadius: 32, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [.white.opacity(0.35), .white.opacity(0.08)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            }
        }
    }
}

private extension Bundle {
    var appVersion: String {
        infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
    }
    var appBuild: String {
        infoDictionary?["CFBundleVersion"] as? String ?? "1"
    }
}
