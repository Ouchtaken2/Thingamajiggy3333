import UIKit

/// Native port of `oMinigame_MusicManiac` from the recovered 2.2.2 GML.
/// The upstream code is tiny: it follows `mus_Carnie`, clicks once per beat,
/// and measures the player's tap offset from the centre of the beat.
final class MusicManiacView: UIView, NativeMinigameView {

    var onStatusChanged: ((_ beat: Int, _ offset: Double) -> Void)?

    private let minigameID = "musicManiac"
    private let bpm = 150.0

    private var surfaceWidth: CGFloat = 640
    private var surfaceHeight: CGFloat = 360
    private var background: [CGImage] = []
    private var musicMan: [CGImage] = []
    private var notes: [CGImage] = []

    private var displayLink: CADisplayLink?
    private var origin = CGPoint.zero
    private var scale: CGFloat = 1

    private var lastBeat = -1
    private var beatOffset = 0.0
    private var fallbackElapsed: TimeInterval = 0

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = UIColor(red: 6/255, green: 6/255, blue: 18/255, alpha: 1)
        contentMode = .redraw
        isMultipleTouchEnabled = false
        startDisplayLink()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        displayLink?.invalidate()
        PortMusicPlayer.shared.stop()
    }

    // MARK: - Configuration / lifecycle

    func configure() {
        guard let minigame = PortManifestStore.shared.minigame(minigameID) else {
            DiagnosticLog.shared.add("musicManiac manifest missing; using built-in fallback",
                                     level: "WARN", source: "native")
            background = []
            musicMan = []
            notes = []
            resetState()
            return
        }

        surfaceWidth = CGFloat(minigame.surfaceWidth)
        surfaceHeight = CGFloat(minigame.surfaceHeight)
        background = loadImages(PortManifestStore.shared.spriteURLs("background", in: minigameID))
        musicMan = loadImages(PortManifestStore.shared.spriteURLs("musicMan", in: minigameID))
        notes = loadImages(PortManifestStore.shared.spriteURLs("note", in: minigameID))

        DiagnosticLog.shared.add(
            "native musicManiac: bg \(background.count), man \(musicMan.count), notes \(notes.count)",
            source: "native"
        )

        resetState()
        PortMusicPlayer.shared.play(id: "music", in: minigameID)
        updateTransform()
        publishStatus()
        setNeedsDisplay()
    }

    private func resetState() {
        lastBeat = -1
        beatOffset = 0
        fallbackElapsed = 0
    }

    private func loadImages(_ urls: [URL]) -> [CGImage] {
        urls.compactMap { UIImage(contentsOfFile: $0.path)?.cgImage }
    }

    private func startDisplayLink() {
        guard displayLink == nil else { return }
        let link = CADisplayLink(target: self, selector: #selector(tick(_:)))
        link.add(to: .main, forMode: .common)
        displayLink = link
    }

    func suspend() {
        displayLink?.isPaused = true
        PortMusicPlayer.shared.pause()
    }

    func resume() {
        displayLink?.isPaused = false
        PortMusicPlayer.shared.resume()
        setNeedsDisplay()
    }

    @objc private func tick(_ link: CADisplayLink) {
        let dt = link.duration > 0 ? min(link.duration, 1/15) : 1/60
        if !PortMusicPlayer.shared.isPlaying {
            // Keep the rhythm playable if the audio asset fails to load.
            fallbackElapsed += dt
        }

        let beat = currentBeat()
        let wholeBeat = Int(floor(beat))
        if wholeBeat != lastBeat {
            lastBeat = wholeBeat
            PortAudioPlayer.shared.play(id: "reveal", in: minigameID, volume: 0.35)
            publishStatus()
        }
        setNeedsDisplay()
    }

    private func currentBeat() -> Double {
        if PortMusicPlayer.shared.isPlaying {
            return PortMusicPlayer.shared.currentTime * (bpm / 60)
        }
        return fallbackElapsed * (bpm / 60)
    }

    private func publishStatus() {
        onStatusChanged?(max(0, lastBeat), beatOffset)
    }

    // MARK: - Input

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first, isInsideSurface(touch.location(in: self)) else { return }
        let beat = currentBeat()
        beatOffset = abs(beat - floor(beat) - 0.5)
        PortAudioPlayer.shared.play(id: "reveal", in: minigameID, volume: 0.7)
        publishStatus()
    }

    private func isInsideSurface(_ point: CGPoint) -> Bool {
        let localX = (point.x - origin.x) / scale
        let localY = (point.y - origin.y) / scale
        return localX >= 0 && localX <= surfaceWidth && localY >= 0 && localY <= surfaceHeight
    }

    // MARK: - Rendering

    override func layoutSubviews() {
        super.layoutSubviews()
        updateTransform()
        setNeedsDisplay()
    }

    private func updateTransform() {
        guard bounds.width > 0, bounds.height > 0 else { return }
        let fit = min(bounds.width / surfaceWidth, bounds.height / surfaceHeight)
        scale = max(0.25, min(CGFloat(AppConfigStore.shared.minigameScale), fit))
        origin = CGPoint(
            x: (bounds.width - surfaceWidth * scale) / 2,
            y: (bounds.height - surfaceHeight * scale) / 2
        )
    }

    override func draw(_ rect: CGRect) {
        guard let context = UIGraphicsGetCurrentContext() else { return }
        updateTransform()

        context.saveGState()
        context.translateBy(x: origin.x, y: origin.y)
        context.scaleBy(x: scale, y: scale)
        context.setAllowsAntialiasing(false)
        context.interpolateQuality = .none

        context.setFillColor(UIColor.black.cgColor)
        context.fill(CGRect(x: 0, y: 0, width: surfaceWidth, height: surfaceHeight))

        let beat = currentBeat()
        let noteOffset = CGFloat(beat - floor(beat)) * 32

        for x in stride(from: CGFloat(0), through: surfaceWidth, by: 160) {
            for y in stride(from: CGFloat(0), through: surfaceHeight, by: 144) {
                drawFirstImage(background, at: CGPoint(x: x, y: y), in: context)
            }
        }

        let manFrame = Int(floor(beat)) % 2
        if manFrame < musicMan.count {
            context.draw(musicMan[manFrame], in: CGRect(x: 32, y: 16,
                                                        width: CGFloat(musicMan[manFrame].width),
                                                        height: CGFloat(musicMan[manFrame].height)))
        }

        guard let note = notes.first else {
            drawFallbackNotes(context: context, offset: noteOffset)
            drawText(context: context)
            context.restoreGState()
            return
        }

        for i in -3...3 {
            let x = CGFloat(i) * 32 + noteOffset + 80
            context.draw(note, in: CGRect(x: x, y: 128,
                                          width: CGFloat(note.width),
                                          height: CGFloat(note.height)))
        }

        drawText(context: context)
        context.restoreGState()
    }

    private func drawFirstImage(_ images: [CGImage], at point: CGPoint, in context: CGContext) {
        guard let image = images.first else { return }
        context.draw(image, in: CGRect(x: point.x, y: point.y,
                                       width: CGFloat(image.width),
                                       height: CGFloat(image.height)))
    }

    private func drawFallbackNotes(context: CGContext, offset: CGFloat) {
        context.setFillColor(UIColor(red: 224/255, green: 248/255, blue: 208/255, alpha: 1).cgColor)
        for i in -3...3 {
            let x = CGFloat(i) * 32 + offset + 80
            context.fill(CGRect(x: x, y: 128, width: 10, height: 12))
        }
    }

    private func drawText(context: CGContext) {
        let beat = currentBeat()
        let light = UIColor(red: 224/255, green: 248/255, blue: 208/255, alpha: 1)
        let font = UIFont(name: "Courier New", size: 16) ?? .boldSystemFont(ofSize: 16)
        let attributes: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: light]

        NSString(string: "Current Beat: \(Int(floor(beat)))").draw(
            at: CGPoint(x: 320, y: 16), withAttributes: attributes
        )
        NSString(string: String(format: "Beat Offset from Intended: %.2f", beatOffset)).draw(
            at: CGPoint(x: 320, y: 32), withAttributes: attributes
        )
        NSString(string: "TAP ON THE BEAT").draw(
            at: CGPoint(x: 320, y: 52), withAttributes: attributes
        )
    }
}
