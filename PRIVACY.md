# Privacy Policy

**Musi — Menu-Bar Music Controller for macOS**
Last updated: 28 November 2026

## Who We Are

Musi is built and maintained by [Mythreyen Sakthivel](https://github.com/mythreyen), an independent developer. There is no company, organisation, or team behind Musi — just one person building a tool they wanted to exist.

## Our Principle

**Musi does not collect, store, transmit, or sell any personal data.** The app runs entirely on your Mac. There are no accounts, no analytics, no telemetry, and no tracking of any kind.

## What Musi Accesses

Musi requests a small number of system permissions to function. Here is exactly what it accesses and why:

### Apple Music / Spotify Playback (Automation Permission)
Musi uses macOS AppleScript automation to read the current track name, artist, album, playback state, and artwork from Apple Music or Spotify. This information never leaves your Mac — it is used solely to display what is playing in the Musi interface.

### Accessibility (Optional)
Musi may request Accessibility permission for smooth window behaviour such as global keyboard shortcuts and event monitoring. This access is used only for local UI interaction and is never used to read screen content or monitor other applications.

### Synchronized Lyrics (Network)
When lyrics are enabled, Musi sends the **track name**, **artist name**, and **song duration** to [LRCLIB](https://lrclib.net) — a free, open-source lyrics API — to fetch synchronized LRC lyrics. No personal information, device identifiers, or usage data is included in these requests. This is the **only network request** Musi makes.

### Local Preferences (UserDefaults)
Musi saves your settings (player layout, appearance, shortcut key, selected audio source, etc.) locally using macOS UserDefaults. These preferences are stored on your Mac and are never transmitted anywhere.

## What Musi Does NOT Do

- ❌ Collect personal information
- ❌ Create or require user accounts
- ❌ Use analytics, crash reporting, or telemetry services
- ❌ Track your listening history
- ❌ Share any data with third parties
- ❌ Use cookies or fingerprinting
- ❌ Phone home or check for updates automatically

## Third-Party Services

| Service | Purpose | Data Sent | Link |
|---------|---------|-----------|------|
| [LRCLIB](https://lrclib.net) | Synchronized lyrics lookup | Track name, artist, duration | [lrclib.net](https://lrclib.net) |

No other third-party services, SDKs, or frameworks that collect data are used.

## Data Storage

All data stays on your Mac. Musi does not operate servers, databases, or cloud infrastructure. If you delete the app, all associated data is removed with it.

## Children's Privacy

Musi does not collect data from anyone, including children. There is nothing to comply with because there is nothing collected.

## Open Source

Musi is open source under the [MIT License](LICENSE). You can audit the full source code at [github.com/mythreyen/musi](https://github.com/mythreyen/musi) to verify every claim in this policy.

## Changes to This Policy

If this policy changes, the update will be reflected in this file with a new "Last updated" date. Since Musi collects no data, meaningful changes are unlikely.

## Contact

If you have questions about this policy, you can reach Mythreyen via [GitHub Issues](https://github.com/mythreyen/musi/issues) or through his [GitHub profile](https://github.com/mythreyen).
