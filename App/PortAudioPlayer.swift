import AVFoundation
import Foundation

/// Small reusable audio player for the curated `PortAssets` sound effect set.
///
/// The recovered game ships OGG files. iOS cannot decode OGG directly, so the
/// import script converts the three Fredsweeper effects to uncompressed CAF
/// files and the manifest points native code at those runtime copies.
final class PortAudioPlayer {
    static let shared = PortAudioPlayer()

    private var players: [URL: [AVAudioPlayer]] = [:]
    private static var sessionReady = false

    private init() {
        Self.prepareSession()
    }

    /// Shared by the one-shot SFX player and the looping music player so they
    /// do not fight over the app's audio session.
    static func prepareSession() {
        guard !sessionReady else { return }
        let session = AVAudioSession.sharedInstance()
        do {
            // Ambient + mixWithOthers avoids interrupting the 2.1.5 web game
            // audio that may still be running underneath the native demo.
            try session.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)
            sessionReady = true
        } catch {
            DiagnosticLog.shared.add("audio session setup failed: \(error)",
                                     level: "WARN", source: "native")
        }
    }

    func play(id: String, in minigameID: String, volume: Float = 0.7) {
        guard Self.sessionReady else { return }
        guard let url = PortManifestStore.shared.audioURL(id, in: minigameID) else {
            DiagnosticLog.shared.add("audio asset '\(id)' missing from manifest",
                                     level: "WARN", source: "native")
            return
        }
        guard FileManager.default.fileExists(atPath: url.path) else {
            DiagnosticLog.shared.add("audio asset file missing: \(url.lastPathComponent)",
                                     level: "WARN", source: "native")
            return
        }

        do {
            let player = try reusablePlayer(for: url)
            player.volume = max(0, min(1, volume))
            player.currentTime = 0
            player.play()
        } catch {
            DiagnosticLog.shared.add("audio play failed for \(id): \(error)",
                                     level: "WARN", source: "native")
        }
    }

    private func reusablePlayer(for url: URL) throws -> AVAudioPlayer {
        if let available = players[url]?.first(where: { !$0.isPlaying }) {
            return available
        }

        let player = try AVAudioPlayer(contentsOf: url)
        player.prepareToPlay()

        var pool = players[url] ?? []
        pool.append(player)
        if pool.count > 8 {
            pool.removeFirst()
        }
        players[url] = pool
        return player
    }
}
