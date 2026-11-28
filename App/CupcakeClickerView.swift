import UIKit

/// Native port of `oMinigame_CupcakeClicker` from the recovered 2.2.2 GML.
/// Small enough to be fully native now, and a good second test of the shared
/// pixel renderer / audio layer.
final class CupcakeClickerView: UIView, NativeMinigameView {

    var onStatusChanged: ((_ score: Int, _ tokens: Int, _ hiScore: Int) -> Void)?

    private let minigameID = "cupcakeClicker"
    private let hiScoreKey = "frickbears3.native.cupcake.hiscore.v1"

    private var surfaceWidth: CGFloat = 160
    private var surfaceHeight: CGFloat = 144
    private var sprites: [CGImage] = []
    private var font = PixelFont(frames: [])

    private var displayLink: CADisplayLink?
    private var origin = CGPoint.zero
    private var scale: CGFloat = 1

    private var score = 0
    private var meter = 0.0
    private var animFrame = 0
    private var blinkFrame = 60
    private var shake = 0.0
    private var cupcakeSize = 1.0
    private var cupcakeAngle = 0.0
    private var cupcakeYSpeed = 0.0
    private var cupcakeY = 0.0

    private let impactFeedback = UIImpactFeedbackGenerator(style: .light)
    private let notifyFeedback = UINotificationFeedbackGenerator()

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
    }

    // MARK: - Configuration / lifecycle

    func configure() {
        guard let minigame = PortManifestStore.shared.minigame(minigameID) else {
            DiagnosticLog.shared.add("cupcakeClicker manifest missing; using built-in fallback",
                                     level: "WARN", source: "native")
            sprites = []
            font = PixelFont(frames: [])
            resetState()
            return
        }

        surfaceWidth = CGFloat(minigame.surfaceWidth)
        surfaceHeight = CGFloat(minigame.surfaceHeight)
        sprites = loadImages(PortManifestStore.shared.spriteURLs("cupcake", in: minigameID))
        font = PixelFont(frames: loadImages(PortManifestStore.shared.fontURLs("gameboy", in: minigameID)))

        DiagnosticLog.shared.add(
            "native cupcakeClicker: cupcake frames \(sprites.count), font frames \(font.frames.count)",
            source: "native"
        )

        resetState()
        updateTransform()
        publishStatus()
        setNeedsDisplay()
    }

    private func resetState() {
        score = 0
        meter = 0
        animFrame = 0
        blinkFrame = Int.random(in: 60...120)
        shake = 0
        cupcakeSize = 1
        cupcakeAngle = 0
        cupcakeYSpeed = 0
        cupcakeY = 0
    }

    private func loadImages(_ urls: [URL]) -> [CGImage] {
        urls.compactMap { UIImage(contentsOfFile: $0.path)?.cgImage }
    }

    private var hiScore: Int {
        get { UserDefaults.standard.integer(forKey: hiScoreKey) }
        set { UserDefaults.standard.set(newValue, forKey: hiScoreKey) }
    }

    private func startDisplayLink() {
        guard displayLink == nil else { return }
        let link = CADisplayLink(target: self, selector: #selector(tick(_:)))
        link.add(to: .main, forMode: .common)
        displayLink = link
    }

    func suspend() {
        displayLink?.isPaused = true
    }

    func resume() {
        displayLink?.isPaused = false
        setNeedsDisplay()
    }

    @objc private func tick(_ link: CADisplayLink) {
        if meter >= 1 {
            cupcakeAngle += 15
            cupcakeSize -= cupcakeSize / 10
            cupcakeYSpeed += 0.3
        }

        cupcakeY += cupcakeYSpeed
        shake -= shake / 10
        animFrame += 1

        if animFrame > blinkFrame {
            let blink = (animFrame - blinkFrame) / 5
            if blink >= 4 {
                blinkFrame = animFrame + Int.random(in: 60...240)
            }
        }

        publishStatus()
        setNeedsDisplay()
    }

    private func publishStatus() {
        onStatusChanged?(score, score / 5, hiScore)
    }

    // MARK: - Input

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first, isInsideSurface(touch.location(in: self)) else { return }
        tapCupcake()
    }

    private func isInsideSurface(_ point: CGPoint) -> Bool {
        let localX = (point.x - origin.x) / scale
        let localY = (point.y - origin.y) / scale
        return localX >= 0 && localX <= surfaceWidth && localY >= 0 && localY <= surfaceHeight
    }

    private func tapCupcake() {
        guard meter < 1 else { return }

        score += 1
        shake = 5
        playImpact()
        PortAudioPlayer.shared.play(id: "reveal", in: minigameID, volume: 0.55)

        if score > hiScore {
            hiScore = score
        }

        meter = min(1, meter + 1.0 / 30.0)
        if meter >= 1 {
            PortAudioPlayer.shared.play(id: "explosion", in: minigameID, volume: 0.9)
            cupcakeYSpeed = -6
            playNotification(.success)
        }

        publishStatus()
    }

    private func playImpact() {
        guard AppConfigStore.shared.hapticsEnabled else { return }
        impactFeedback.impactOccurred()
    }

    private func playNotification(_ type: UINotificationFeedbackGenerator.FeedbackType) {
        guard AppConfigStore.shared.hapticsEnabled else { return }
        notifyFeedback.notificationOccurred(type)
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
        scale = max(0.5, min(CGFloat(AppConfigStore.shared.minigameScale), fit))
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

        let surfaceColor = UIColor(red: 0, green: 47/255, blue: 51/255, alpha: 1)
        context.setFillColor(surfaceColor.cgColor)
        context.fill(CGRect(x: 0, y: 0, width: surfaceWidth, height: surfaceHeight))

        let light = UIColor(red: 224/255, green: 248/255, blue: 208/255, alpha: 1)
        font.draw(String(score), at: CGPoint(x: 2, y: 2), in: context, color: light)
        let tokensText = String(score / 5)
        font.draw(tokensText, at: CGPoint(x: 158 - font.width(of: tokensText), y: 2),
                  in: context, color: light)

        drawCupcake(context: context)
        drawMeter(context: context, color: light)

        context.restoreGState()
    }

    private func drawCupcake(context: CGContext) {
        let frame = cupcakeAnimationFrame()
        guard frame >= 0, frame < sprites.count, cupcakeSize > 0 else { return }

        let image = sprites[frame]
        let width = CGFloat(image.width)
        let height = CGFloat(image.height)
        let shakeRange = Int(round(shake))
        let shakeX = shakeRange > 0 ? CGFloat(Int.random(in: -shakeRange...shakeRange)) : 0
        let shakeY = shakeRange > 0 ? CGFloat(Int.random(in: -shakeRange...shakeRange)) : 0

        context.saveGState()
        context.translateBy(x: 80 + shakeX, y: 72 + cupcakeY + shakeY)
        context.rotate(by: CGFloat(cupcakeAngle) * .pi / 180)
        context.scaleBy(x: CGFloat(cupcakeSize), y: CGFloat(cupcakeSize))
        context.draw(image, in: CGRect(x: -width / 2, y: -height / 2, width: width, height: height))
        context.restoreGState()
    }

    private func cupcakeAnimationFrame() -> Int {
        if Int(round(shake)) > 0 || meter >= 1 {
            return 3
        }
        guard animFrame > blinkFrame else { return 0 }

        let blink = (animFrame - blinkFrame) / 5
        return max(0, min(2, 2 - abs(blink - 2)))
    }

    private func drawMeter(context: CGContext, color: UIColor) {
        context.setFillColor(color.cgColor)
        context.fill(CGRect(x: 0, y: 140, width: surfaceWidth * CGFloat(meter), height: 4))
    }
}
