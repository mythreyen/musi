import AppKit
import SwiftUI

// ─────────────────────────────────────────────────────────────
// MARK: - Mock Controller for Pixel-Perfect Product Snapshots
// ─────────────────────────────────────────────────────────────

class MockMusicController: MusicController {
    override init(isMock: Bool = true) {
        super.init(isMock: true)
        self.trackName = "Blinding Lights"
        self.artistName = "The Weeknd"
        self.albumName = "After Hours"
        self.duration = 200.0
        self.currentTime = 82.0
        self.isPlaying = true
        self.volume = 72.0
        self.isShuffleEnabled = true
        self.repeatMode = "all"
        self.showPlaybackControls = true
        self.resolvedPlayer = "Music" // Apple Music mode so Play Playlist button is active
        self.playlists = ["Top Hits 2026", "Synthwave Nights", "Late Night Drive", "Focus & Flow", "Favorites"]
        
        let art = SnapshotGenerator.loadRealAlbumArt()
        self.albumArt = art
        self.dominantColor = AlbumColorExtractor.extract(from: art)
        
        self.lyrics = [
            LyricLine(time: 64.0, text: "I've been on my own for long enough"),
            LyricLine(time: 70.0, text: "Maybe you can show me how to love, maybe"),
            LyricLine(time: 76.0, text: "I'm going through withdrawals"),
            LyricLine(time: 82.0, text: "You don't even have to do too much"),
            LyricLine(time: 87.0, text: "You can turn me on with just a touch, baby"),
            LyricLine(time: 93.0, text: "I look around and Sin City's cold and empty"),
            LyricLine(time: 99.0, text: "No one's around to judge me")
        ]
        self.activeLyricIndex = 3
        self.showLyrics = true
    }
}

// ─────────────────────────────────────────────────────────────
// MARK: - Snapshot Generator
// ─────────────────────────────────────────────────────────────

@MainActor
enum SnapshotGenerator {
    
    static func generateAll() {
        print("🎬 [SnapshotGenerator] Beginning high-resolution product snapshot capture...")
        
        let targetDir = findImagesDirectory()
        print("📁 [SnapshotGenerator] Target directory: \(targetDir.path)")
        
        let mock = MockMusicController()
        // 1. Standard Player (Large view with real album art, clean scrubber, and playlist button)
        print("📸 Capturing screenshot-standard.png...")
        mock.playerStyle = .standard
        let standardView = StandardPlayerView()
            .environmentObject(mock as MusicController)
            .environment(\.isSnapshotMode, true)
            .environment(\.forceControlsVisible, false)
            .shadow(color: .black.opacity(0.48), radius: 26, x: 0, y: 14)
            .shadow(color: .black.opacity(0.20), radius: 8, x: 0, y: 2)
            .padding(95)
        save(render(view: standardView), to: targetDir.appendingPathComponent("screenshot-standard.png"))
        
        // 2. Mini Player (Medium view with real album art, full-width playback bar, and title)
        print("📸 Capturing screenshot-mini.png...")
        mock.playerStyle = .mini
        let miniView = MiniPlayerView()
            .environmentObject(mock as MusicController)
            .environment(\.isSnapshotMode, true)
            .environment(\.forceControlsVisible, false)
            .shadow(color: .black.opacity(0.48), radius: 26, x: 0, y: 14)
            .shadow(color: .black.opacity(0.20), radius: 8, x: 0, y: 2)
            .padding(95)
        save(render(view: miniView), to: targetDir.appendingPathComponent("screenshot-mini.png"))
        
        // 3. Compact Player (Smallest view with full real album art and bottom scrubber)
        print("📸 Capturing screenshot-compact.png...")
        mock.playerStyle = .compact
        let compactView = CompactPlayerView()
            .environmentObject(mock as MusicController)
            .environment(\.isSnapshotMode, true)
            .environment(\.forceControlsVisible, false)
            .shadow(color: .black.opacity(0.48), radius: 26, x: 0, y: 14)
            .shadow(color: .black.opacity(0.20), radius: 8, x: 0, y: 2)
            .padding(95)
        save(render(view: compactView), to: targetDir.appendingPathComponent("screenshot-compact.png"))
        
        // 4. Live Lyrics Window (Standard size: 280x570)
        print("📸 Capturing screenshot-lyrics.png and screenshot-lyrics-standard.png...")
        let lyricsStandardView = LyricsWindowView()
            .frame(width: 280, height: 570)
            .environmentObject(mock as MusicController)
            .environment(\.isSnapshotMode, true)
            .environment(\.forceControlsVisible, false)
            .shadow(color: .black.opacity(0.48), radius: 26, x: 0, y: 14)
            .shadow(color: .black.opacity(0.20), radius: 8, x: 0, y: 2)
            .padding(95)
        save(render(view: lyricsStandardView), to: targetDir.appendingPathComponent("screenshot-lyrics.png"))
        save(render(view: lyricsStandardView), to: targetDir.appendingPathComponent("screenshot-lyrics-standard.png"))
        
        // 4b. Live Lyrics Window (Mini form factor height: 280x380)
        print("📸 Capturing screenshot-lyrics-mini.png...")
        let lyricsMiniView = LyricsWindowView()
            .frame(width: 280, height: 380)
            .environmentObject(mock as MusicController)
            .environment(\.isSnapshotMode, true)
            .environment(\.forceControlsVisible, false)
            .shadow(color: .black.opacity(0.48), radius: 26, x: 0, y: 14)
            .shadow(color: .black.opacity(0.20), radius: 8, x: 0, y: 2)
            .padding(95)
        save(render(view: lyricsMiniView), to: targetDir.appendingPathComponent("screenshot-lyrics-mini.png"))
        
        // 4c. Live Lyrics Window (Compact form factor height: 280x260)
        print("📸 Capturing screenshot-lyrics-compact.png...")
        let lyricsCompactView = LyricsWindowView()
            .frame(width: 280, height: 260)
            .environmentObject(mock as MusicController)
            .environment(\.isSnapshotMode, true)
            .environment(\.forceControlsVisible, false)
            .shadow(color: .black.opacity(0.48), radius: 26, x: 0, y: 14)
            .shadow(color: .black.opacity(0.20), radius: 8, x: 0, y: 2)
            .padding(95)
        save(render(view: lyricsCompactView), to: targetDir.appendingPathComponent("screenshot-lyrics-compact.png"))
        
        // 5. Settings Window (Dark Mode)
        print("📸 Capturing screenshot-settings-dark.png...")
        let vmDark = SettingsViewModel(musicController: mock)
        vmDark.settingsAppearance = SettingsAppearanceMode.dark.rawValue
        let settingsDarkView = PreferencesView(viewModel: vmDark, initialTab: .appearance)
            .shadow(color: .black.opacity(0.48), radius: 26, x: 0, y: 14)
            .shadow(color: .black.opacity(0.20), radius: 8, x: 0, y: 2)
            .padding(140)
        save(render(view: settingsDarkView), to: targetDir.appendingPathComponent("screenshot-settings-dark.png"))
        
        // 6. Settings Window (Light Mode)
        print("📸 Capturing screenshot-settings-light.png...")
        let vmLight = SettingsViewModel(musicController: mock)
        vmLight.settingsAppearance = SettingsAppearanceMode.light.rawValue
        let settingsLightView = PreferencesView(viewModel: vmLight, initialTab: .appearance)
            .shadow(color: .black.opacity(0.35), radius: 26, x: 0, y: 14)
            .shadow(color: .black.opacity(0.16), radius: 8, x: 0, y: 2)
            .padding(140)
        save(render(view: settingsLightView), to: targetDir.appendingPathComponent("screenshot-settings-light.png"))
        
        // 7a. Standard Player + Lyrics Docked (Hero Docked Player)
        print("📸 Capturing screenshot-standard-lyrics.png & musi-player.png...")
        mock.playerStyle = .standard
        let standardDockedView = HStack(spacing: 14) {
            StandardPlayerView()
            LyricsWindowView()
                .frame(width: 280, height: 570)
        }
        .environmentObject(mock as MusicController)
        .environment(\.isSnapshotMode, true)
        .environment(\.forceControlsVisible, false)
        .shadow(color: .black.opacity(0.50), radius: 30, x: 0, y: 16)
        .shadow(color: .black.opacity(0.22), radius: 10, x: 0, y: 3)
        .padding(110)
        save(render(view: standardDockedView), to: targetDir.appendingPathComponent("screenshot-standard-lyrics.png"))
        save(render(view: standardDockedView), to: targetDir.appendingPathComponent("musi-player.png"))
        
        // 7b. Mini Player + Lyrics Docked (top-aligned, height 380)
        print("📸 Capturing screenshot-mini-lyrics.png...")
        mock.playerStyle = .mini
        let miniDockedView = HStack(alignment: .top, spacing: 14) {
            MiniPlayerView()
            LyricsWindowView()
                .frame(width: 280, height: 380)
        }
        .environmentObject(mock as MusicController)
        .environment(\.isSnapshotMode, true)
        .environment(\.forceControlsVisible, false)
        .shadow(color: .black.opacity(0.50), radius: 30, x: 0, y: 16)
        .shadow(color: .black.opacity(0.22), radius: 10, x: 0, y: 3)
        .padding(110)
        save(render(view: miniDockedView), to: targetDir.appendingPathComponent("screenshot-mini-lyrics.png"))
        
        // 7c. Compact Player + Lyrics Docked (top-aligned, height 260)
        print("📸 Capturing screenshot-compact-lyrics.png...")
        mock.playerStyle = .compact
        let compactDockedView = HStack(alignment: .top, spacing: 14) {
            CompactPlayerView()
            LyricsWindowView()
                .frame(width: 280, height: 260)
        }
        .environmentObject(mock as MusicController)
        .environment(\.isSnapshotMode, true)
        .environment(\.forceControlsVisible, false)
        .shadow(color: .black.opacity(0.50), radius: 30, x: 0, y: 16)
        .shadow(color: .black.opacity(0.22), radius: 10, x: 0, y: 3)
        .padding(110)
        save(render(view: compactDockedView), to: targetDir.appendingPathComponent("screenshot-compact-lyrics.png"))
        
        // 8. Repository Showcase Banner (Featuring ALL 4 layouts: Standard, Mini, Compact, and Lyrics)
        print("📸 Capturing musi-banner.png...")
        let logoPath = targetDir.appendingPathComponent("Musi logo.png").path
        let logoImage = NSImage(contentsOfFile: logoPath)
        let bannerView = MusiBannerView(music: mock, logoImage: logoImage)
        save(render(view: bannerView), to: targetDir.appendingPathComponent("musi-banner.png"))
        
        print("✨ [SnapshotGenerator] All product screenshots captured successfully!")
    }
    
    // MARK: - Core Rendering
    
    static func render<V: View>(view: V, scale: CGFloat = 2.0) -> Data? {
        let renderer = ImageRenderer(content: view)
        renderer.scale = scale
        guard let nsImage = renderer.nsImage,
              let tiff = nsImage.tiffRepresentation,
              let rep = NSBitmapImageRep(data: tiff),
              let pngData = rep.representation(using: .png, properties: [:]) else {
            return nil
        }
        return pngData
    }
    
    nonisolated static func save(_ data: Data?, to url: URL) {
        guard let data = data else {
            print("❌ Failed to render image for \(url.lastPathComponent)")
            return
        }
        do {
            try data.write(to: url, options: .atomic)
            print("   ✅ Saved \(url.lastPathComponent) (\(data.count / 1024) KB)")
        } catch {
            print("❌ Error writing \(url.lastPathComponent): \(error)")
        }
    }
    
    nonisolated static func findImagesDirectory() -> URL {
        let defaultPath = URL(fileURLWithPath: "/Users/myth/Desktop/Code/Musi/docs/images")
        if FileManager.default.fileExists(atPath: defaultPath.path) {
            return defaultPath
        }
        
        let currentPath = URL(fileURLWithPath: FileManager.default.currentDirectoryPath).appendingPathComponent("docs/images")
        if FileManager.default.fileExists(atPath: currentPath.path) {
            return currentPath
        }
        
        return defaultPath
    }
    
    // MARK: - Real Album Art Loader (With Fallback)
    
    nonisolated static func loadRealAlbumArt() -> NSImage {
        // Try absolute project path first to get fresh asset
        let path = "/Users/myth/Desktop/Code/Musi/Musi/SampleAlbumArt.jpg"
        if let data = try? Data(contentsOf: URL(fileURLWithPath: path)),
           let img = NSImage(data: data) {
            print("✅ [loadRealAlbumArt] Loaded SampleAlbumArt from Data at \(path) (size: \(img.size))")
            return img
        }
        
        let fallbackPath = URL(fileURLWithPath: FileManager.default.currentDirectoryPath).appendingPathComponent("Musi/SampleAlbumArt.jpg").path
        if let data = try? Data(contentsOf: URL(fileURLWithPath: fallbackPath)),
           let img = NSImage(data: data) {
            print("✅ [loadRealAlbumArt] Loaded SampleAlbumArt from Data at \(fallbackPath) (size: \(img.size))")
            return img
        }

        // Try Bundle resources
        if let bundleUrl = Bundle.main.url(forResource: "SampleAlbumArt", withExtension: "jpg"),
           let img = NSImage(contentsOf: bundleUrl) {
            print("✅ [loadRealAlbumArt] Loaded SampleAlbumArt from Bundle.main: \(bundleUrl.path)")
            return img
        }
        
        print("❌ [loadRealAlbumArt] Could not find SampleAlbumArt.jpg anywhere!")
        return generatePristineAlbumArt()
    }
    
    nonisolated static func generatePristineAlbumArt(size: CGSize = CGSize(width: 800, height: 800)) -> NSImage {
        let img = NSImage(size: size)
        img.lockFocus()
        NSColor(red: 0.08, green: 0.08, blue: 0.12, alpha: 1.0).setFill()
        NSRect(origin: .zero, size: size).fill()
        img.unlockFocus()
        return img
    }
}

// ─────────────────────────────────────────────────────────────
// MARK: - Full Showcase Banner View (Featuring ALL Form Factors)
// ─────────────────────────────────────────────────────────────

struct MusiBannerView: View {
    @ObservedObject var music: MusicController
    let logoImage: NSImage?
    
    var body: some View {
        ZStack {
            // Dark futuristic desktop canvas
            LinearGradient(
                colors: [
                    Color(red: 0.04, green: 0.04, blue: 0.07),
                    Color(red: 0.07, green: 0.06, blue: 0.14),
                    Color(red: 0.10, green: 0.08, blue: 0.18),
                    Color(red: 0.04, green: 0.04, blue: 0.08)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            
            // Vibrant ambient glows
            Circle()
                .fill(Color(red: 0.54, green: 0.36, blue: 0.96).opacity(0.30))
                .frame(width: 550, height: 550)
                .blur(radius: 90)
                .offset(x: -250, y: -80)
            
            Circle()
                .fill(Color(red: 0.92, green: 0.28, blue: 0.60).opacity(0.25))
                .frame(width: 600, height: 600)
                .blur(radius: 110)
                .offset(x: 350, y: 40)
            
            Circle()
                .fill(Color(red: 0.23, green: 0.51, blue: 0.96).opacity(0.20))
                .frame(width: 450, height: 450)
                .blur(radius: 90)
                .offset(x: 100, y: 220)
            
            HStack(spacing: 20) {
                // Left Column: Branding and Features
                VStack(alignment: .leading, spacing: 18) {
                    HStack(spacing: 16) {
                        if let logo = logoImage {
                            Image(nsImage: logo)
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                                .frame(width: 68, height: 68)
                                .shadow(color: .purple.opacity(0.5), radius: 14, x: 0, y: 4)
                        }
                        
                        Text("Musi")
                            .font(.system(size: 64, weight: .heavy, design: .rounded))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [.white, Color(white: 0.88)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                    }
                    
                    Text("A focused, beautiful music controller for macOS.")
                        .font(.system(size: 22, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.92))
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                    
                    Text("Instant access to playback without taking over your screen. Four flexible form factors, live synced LRC lyrics, and fluid liquid glass.")
                        .font(.system(size: 14, weight: .regular, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.65))
                        .lineSpacing(4)
                        .fixedSize(horizontal: false, vertical: true)
                    
                    VStack(alignment: .leading, spacing: 10) {
                        BannerFeaturePill(icon: "applelogo", title: "Apple Music & Spotify Support")
                        BannerFeaturePill(icon: "quote.bubble.fill", title: "Live Synchronized LRC Lyrics")
                        BannerFeaturePill(icon: "square.grid.2x2.fill", title: "Standard, Mini & Compact Layouts")
                        BannerFeaturePill(icon: "sparkles", title: "Fluid Liquid Glass Form Factors")
                    }
                    .padding(.top, 4)
                }
                .frame(width: 450, alignment: .leading)
                .padding(.leading, 60)
                
                Spacer()
                
                // Right Column: Showcase ALL 4 Views with Real Depth
                ZStack {
                    // 1. Mini Player across the top
                    MiniPlayerView()
                        .environmentObject(music)
                        .environment(\.isSnapshotMode, true)
                        .environment(\.forceControlsVisible, false)
                        .scaleEffect(0.74)
                        .shadow(color: .black.opacity(0.55), radius: 24, x: 0, y: 14)
                        .offset(x: 20, y: -200)
                    
                    // 2. Compact Player (Fixed square form factor) on the bottom left
                    CompactPlayerView()
                        .environmentObject(music)
                        .environment(\.isSnapshotMode, true)
                        .environment(\.forceControlsVisible, false)
                        .scaleEffect(0.82)
                        .shadow(color: .black.opacity(0.60), radius: 26, x: -10, y: 16)
                        .offset(x: -185, y: 80)
                    
                    // 3. Live Synchronized Lyrics Window on the right
                    LyricsWindowView()
                        .frame(width: 280, height: 570)
                        .environmentObject(music)
                        .environment(\.isSnapshotMode, true)
                        .environment(\.forceControlsVisible, false)
                        .scaleEffect(0.76)
                        .shadow(color: .black.opacity(0.55), radius: 28, x: 12, y: 16)
                        .offset(x: 220, y: 35)
                    
                    // 4. Standard Player prominently in the center-foreground
                    StandardPlayerView()
                        .environmentObject(music)
                        .environment(\.isSnapshotMode, true)
                        .environment(\.forceControlsVisible, false)
                        .scaleEffect(0.80)
                        .shadow(color: .black.opacity(0.70), radius: 36, x: -8, y: 22)
                        .shadow(color: .purple.opacity(0.28), radius: 45, x: -4, y: 12)
                        .offset(x: 10, y: 35)
                }
                .frame(width: 730, height: 600)
                .padding(.trailing, 30)
            }
        }
        .frame(width: 1280, height: 640)
        .clipped()
    }
}

struct BannerFeaturePill: View {
    let icon: String
    let title: String
    
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Color(red: 0.85, green: 0.70, blue: 1.0))
            Text(title)
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundStyle(.white.opacity(0.90))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.white.opacity(0.08))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.14), lineWidth: 1)
                )
        )
    }
}
