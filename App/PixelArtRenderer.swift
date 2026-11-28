import UIKit

/// Glyph layout for the recovered `sFontGameboy` sprite font.
///
/// Frame layout matches the GameMaker font: A-Z at 0-25, a-z at 32-57,
/// digits at 64-73, colon at 77 and blank at 79.
enum PixelGlyphMap {
    static func index(for character: Character) -> Int {
        guard let scalar = String(character).unicodeScalars.first?.value else { return 79 }
        if scalar >= 65 && scalar <= 90 { return Int(scalar - 65) }
        if scalar >= 97 && scalar <= 122 { return 32 + Int(scalar - 97) }
        if scalar >= 48 && scalar <= 57 { return 64 + Int(scalar - 48) }
        if scalar == 58 { return 77 }
        return 79
    }
}

struct PixelFont {
    let frames: [CGImage]

    func width(of text: String) -> CGFloat {
        guard !frames.isEmpty else { return CGFloat(text.count * 5) }
        let total = text.reduce(CGFloat(0)) { width, character in
            let index = PixelGlyphMap.index(for: character)
            let glyphWidth = index < frames.count ? CGFloat(frames[index].width) : 4
            return width + glyphWidth + 1
        }
        return max(0, total - 1)
    }

    func draw(_ text: String, at point: CGPoint, in context: CGContext, color: UIColor) {
        if frames.isEmpty {
            NSString(string: text).draw(at: point, withAttributes: [
                .font: UIFont.systemFont(ofSize: 7, weight: .bold),
                .foregroundColor: color
            ])
            return
        }

        var cursorX = point.x
        for character in text {
            let index = PixelGlyphMap.index(for: character)
            guard index < frames.count else {
                cursorX += 4
                continue
            }
            let image = frames[index]
            let glyphWidth = CGFloat(image.width)
            let glyphHeight = CGFloat(image.height)
            let glyphY = point.y + max(0, (7 - glyphHeight) / 2)
            context.draw(image, in: CGRect(x: cursorX, y: glyphY, width: glyphWidth, height: glyphHeight))
            cursorX += glyphWidth + 1
        }
    }
}

/// Minimal protocol shared by native minigame views so the host controller can
/// pause/resume them without knowing their concrete type.
protocol NativeMinigameView: AnyObject {
    func suspend()
    func resume()
}
