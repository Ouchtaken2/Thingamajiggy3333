import AVFoundation
import Foundation

/// Looping music player for the small native minigames. The recovered OGG
/// tracks are converted to `.m4a` by `Scripts/import-port-assets.ps1` because
/// iOS cannot decode OGG; `.m4a` keeps the bundle far smaller than PCM CAF.
final class PortMusicPlayer {
    static let shared = PortMusicPlayer()

    private var player: AVAudioPlayer?

    private init() {
        PortAudioPlayer.prepareSession()
    }

    @discardableResult
    func play(id: String, in minigameID: String, volume: Float = 0.45) -> Bool {
        stop()

        guard let url = PortManifestStore.shared.audioURL(id, in: minigameID) else {
            DiagnosticLog.shared.add("music asset '\(id)' missing from manifest",
                                     level: "WARN", source: "native")
            return false
        }
        guard FileManager.default.fileExists(atPath: url.path) else {
            DiagnosticLog.shared.add("music asset file missing: \(url.lastPathComponent)",
                                     level: "WARN", source: "native")
            return false
        }

        do {
            let player = try AVAudioPlayer(contentsOf: url)
            player.numberOfLoops = -1
            player.volume = max(0, min(1, volume))
            player.prepareToPlay()
            player.play()
            self.player = player
            DiagnosticLog.shared.add("native music started: \(url.lastPathComponent)",
                                     source: "native")
            return true
        } catch {
            DiagnosticLog.shared.add("music play failed for \(id): \(error)",
                                     level: "WARN", source: "native")
            return false
        }
    }

    var isPlaying: Bool { player?.isPlaying ?? false }

    var currentTime: TimeInterval { player?.currentTime ?? 0 }

    func pause() {
        player?.pause()
    }

    func resume() {
        PortAudioPlayer.prepareSession()
        try? AVAudioSession.sharedInstance().setActive(true)
        guard let player, !player.isPlaying else { return }
        player.play()
    }

    func stop() {
        player?.stop()
        player = nil
    }
}
