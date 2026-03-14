import UIKit
import CoreText
import CoreGraphics

// MARK: - TracingPathProvider

/// Derives CGPath outlines for any character from a font at runtime using CoreText.
/// Paths are cached after the first extraction. All public methods are safe to call
/// from the main thread; the initial extraction is lightweight (< 1 ms per glyph).
final class TracingPathProvider {

    static let shared = TracingPathProvider()

    // MARK: - Public API

    /// Returns a CGPath for `character` scaled and positioned to fit within `rect`,
    /// with the Y-axis flipped to match UIKit/SwiftUI screen coordinates.
    func path(for character: String, fitting rect: CGRect) -> CGPath? {
        guard let normalised = normalisedPath(for: character) else { return nil }
        return fitPath(normalised, in: rect)
    }

    /// Returns evenly-spaced sample points along the character outline for accuracy checking.
    /// Points are in screen coordinates (Y-down), matching the given `rect`.
    func samplePoints(for character: String, fitting rect: CGRect, count: Int = 150) -> [CGPoint] {
        guard let path = self.path(for: character, fitting: rect) else { return [] }
        return sample(path: path, count: count)
    }

    // MARK: - Private: font & cache

    private let ctFont: CTFont
    private var cache: [String: CGPath] = [:]

    private init() {
        let size: CGFloat = 300
        // Prefer Chalkduster (chalk-like, child-friendly), fall back to heavy system font.
        let uiFont = UIFont(name: "Chalkduster", size: size)
                  ?? UIFont.systemFont(ofSize: size, weight: .heavy)
        ctFont = uiFont as CTFont
    }

    // MARK: - Private: path extraction

    private func normalisedPath(for character: String) -> CGPath? {
        if let cached = cache[character] { return cached }
        guard let raw = extractRawPath(for: character) else { return nil }
        let normalised = normalise(raw)
        cache[character] = normalised
        return normalised
    }

    /// Uses CoreText to obtain the raw glyph outline in font coordinate space (Y-up).
    private func extractRawPath(for character: String) -> CGPath? {
        var utf16  = Array(character.utf16)
        var glyph  = CGGlyph(0)
        guard CTFontGetGlyphsForCharacters(ctFont, &utf16, &glyph, 1), glyph != 0 else {
            return nil
        }
        return CTFontCreatePathForGlyph(ctFont, glyph, nil)
    }

    /// Normalises a CoreText path so that its bounding box maps to (0,0)→(1,1).
    /// The Y axis remains in CoreText orientation (Y increases upward).
    private func normalise(_ path: CGPath) -> CGPath {
        let box = path.boundingBoxOfPath
        guard box.width > 0, box.height > 0 else { return path }
        var t = CGAffineTransform(translationX: -box.minX, y: -box.minY)
        t = t.scaledBy(x: 1.0 / box.width, y: 1.0 / box.height)
        return path.copy(using: &t) ?? path
    }

    // MARK: - Private: coordinate mapping to screen rect

    /// Fits a normalised (Y-up) path into a UIKit rect (Y-down) with 12 % padding on all sides.
    private func fitPath(_ path: CGPath, in rect: CGRect) -> CGPath {
        let padding: CGFloat = 0.12
        let r = rect.insetBy(dx: rect.width * padding, dy: rect.height * padding)
        // Map (0,0) → (r.minX, r.maxY) and (1,1) → (r.maxX, r.minY)
        // i.e. translate to bottom-left of inset rect, scale width positively and height negatively.
        var t = CGAffineTransform(translationX: r.minX, y: r.maxY)
        t = t.scaledBy(x: r.width, y: -r.height)
        return path.copy(using: &t) ?? path
    }

    // MARK: - Private: path sampling

    /// Walks all CGPath elements and collects densely-interpolated points, then downsamples.
    func sample(path: CGPath, count: Int) -> [CGPoint] {
        var pts: [CGPoint] = []
        var cur = CGPoint.zero

        path.applyWithBlock { elem in
            switch elem.pointee.type {
            case .moveToPoint:
                cur = elem.pointee.points[0]

            case .addLineToPoint:
                let end = elem.pointee.points[0]
                pts += lerp(from: cur, to: end, steps: 6)
                cur = end

            case .addQuadCurveToPoint:
                let ctrl = elem.pointee.points[0]
                let end  = elem.pointee.points[1]
                pts += quadBezier(from: cur, ctrl: ctrl, to: end, steps: 10)
                cur = end

            case .addCurveToPoint:
                let c1  = elem.pointee.points[0]
                let c2  = elem.pointee.points[1]
                let end = elem.pointee.points[2]
                pts += cubicBezier(from: cur, c1: c1, c2: c2, to: end, steps: 14)
                cur = end

            case .closeSubpath:
                break
            @unknown default:
                break
            }
        }

        guard pts.count > 1 else { return pts }
        if pts.count <= count { return pts }

        let stride = Double(pts.count) / Double(count)
        return (0..<count).map { pts[Int(Double($0) * stride)] }
    }

    // MARK: - Bezier helpers

    private func lerp(from a: CGPoint, to b: CGPoint, steps: Int) -> [CGPoint] {
        (0...steps).map { i -> CGPoint in
            let t = CGFloat(i) / CGFloat(steps)
            return CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t)
        }
    }

    private func quadBezier(from a: CGPoint, ctrl c: CGPoint, to b: CGPoint, steps: Int) -> [CGPoint] {
        (0...steps).map { i -> CGPoint in
            let t  = CGFloat(i) / CGFloat(steps)
            let mt = 1 - t
            return CGPoint(
                x: mt * mt * a.x + 2 * mt * t * c.x + t * t * b.x,
                y: mt * mt * a.y + 2 * mt * t * c.y + t * t * b.y
            )
        }
    }

    private func cubicBezier(from a: CGPoint, c1: CGPoint, c2: CGPoint, to b: CGPoint, steps: Int) -> [CGPoint] {
        (0...steps).map { i -> CGPoint in
            let t  = CGFloat(i) / CGFloat(steps)
            let mt = 1 - t
            return CGPoint(
                x: mt*mt*mt*a.x + 3*mt*mt*t*c1.x + 3*mt*t*t*c2.x + t*t*t*b.x,
                y: mt*mt*mt*a.y + 3*mt*mt*t*c1.y + 3*mt*t*t*c2.y + t*t*t*b.y
            )
        }
    }
}

// MARK: - StrokeOrderLibrary

/// Provides suggested stroke-start waypoints (normalised, Y-down 0→1) for common characters.
/// Used to draw numbered arrows on the tracing canvas.
struct StrokeOrderLibrary {

    struct Hint: Identifiable {
        let id       = UUID()
        let stroke   : Int      // 1-indexed
        let position : CGPoint  // normalised (0–1) in Y-down screen space
        let angle    : Double   // radians, direction the arrow points
    }

    /// Returns stroke-order hints for the given character display string.
    static func hints(for character: String) -> [Hint] {
        return data[character] ?? []
    }

    // Normalised positions assume (0,0) top-left, (1,1) bottom-right of the character box.
    // These are approximate pedagogical guides, not pixel-perfect paths.
    private static let data: [String: [Hint]] = [
        // --- Uppercase letters ---
        "A": [
            Hint(stroke: 1, position: CGPoint(x: 0.50, y: 0.05), angle: -.pi * 0.75),
            Hint(stroke: 2, position: CGPoint(x: 0.50, y: 0.05), angle: -.pi * 0.25),
            Hint(stroke: 3, position: CGPoint(x: 0.20, y: 0.55), angle: 0),
        ],
        "B": [
            Hint(stroke: 1, position: CGPoint(x: 0.20, y: 0.05), angle: .pi / 2),
            Hint(stroke: 2, position: CGPoint(x: 0.20, y: 0.05), angle: 0),
        ],
        "C": [
            Hint(stroke: 1, position: CGPoint(x: 0.80, y: 0.20), angle: .pi),
        ],
        "D": [
            Hint(stroke: 1, position: CGPoint(x: 0.20, y: 0.05), angle: .pi / 2),
            Hint(stroke: 2, position: CGPoint(x: 0.20, y: 0.05), angle: 0),
        ],
        "E": [
            Hint(stroke: 1, position: CGPoint(x: 0.20, y: 0.05), angle: .pi / 2),
            Hint(stroke: 2, position: CGPoint(x: 0.20, y: 0.05), angle: 0),
            Hint(stroke: 3, position: CGPoint(x: 0.20, y: 0.50), angle: 0),
            Hint(stroke: 4, position: CGPoint(x: 0.20, y: 0.95), angle: 0),
        ],
        "F": [
            Hint(stroke: 1, position: CGPoint(x: 0.20, y: 0.05), angle: .pi / 2),
            Hint(stroke: 2, position: CGPoint(x: 0.20, y: 0.05), angle: 0),
            Hint(stroke: 3, position: CGPoint(x: 0.20, y: 0.50), angle: 0),
        ],
        "H": [
            Hint(stroke: 1, position: CGPoint(x: 0.20, y: 0.05), angle: .pi / 2),
            Hint(stroke: 2, position: CGPoint(x: 0.80, y: 0.05), angle: .pi / 2),
            Hint(stroke: 3, position: CGPoint(x: 0.20, y: 0.50), angle: 0),
        ],
        "I": [
            Hint(stroke: 1, position: CGPoint(x: 0.50, y: 0.05), angle: .pi / 2),
        ],
        "L": [
            Hint(stroke: 1, position: CGPoint(x: 0.20, y: 0.05), angle: .pi / 2),
            Hint(stroke: 2, position: CGPoint(x: 0.20, y: 0.95), angle: 0),
        ],
        "O": [
            Hint(stroke: 1, position: CGPoint(x: 0.50, y: 0.05), angle: .pi),
        ],
        "T": [
            Hint(stroke: 1, position: CGPoint(x: 0.10, y: 0.05), angle: 0),
            Hint(stroke: 2, position: CGPoint(x: 0.50, y: 0.05), angle: .pi / 2),
        ],
        "V": [
            Hint(stroke: 1, position: CGPoint(x: 0.10, y: 0.05), angle: .pi * 0.75),
            Hint(stroke: 2, position: CGPoint(x: 0.90, y: 0.05), angle: .pi * 1.25),
        ],
        "X": [
            Hint(stroke: 1, position: CGPoint(x: 0.10, y: 0.05), angle: .pi * 0.75),
            Hint(stroke: 2, position: CGPoint(x: 0.90, y: 0.05), angle: .pi * 1.25),
        ],
        // --- Numbers ---
        "0": [ Hint(stroke: 1, position: CGPoint(x: 0.50, y: 0.05), angle: .pi) ],
        "1": [ Hint(stroke: 1, position: CGPoint(x: 0.50, y: 0.05), angle: .pi / 2) ],
        "2": [ Hint(stroke: 1, position: CGPoint(x: 0.20, y: 0.20), angle: 0) ],
        "3": [ Hint(stroke: 1, position: CGPoint(x: 0.20, y: 0.20), angle: 0) ],
        "4": [
            Hint(stroke: 1, position: CGPoint(x: 0.65, y: 0.05), angle: .pi / 2),
            Hint(stroke: 2, position: CGPoint(x: 0.20, y: 0.05), angle: .pi * 0.75),
        ],
        "5": [
            Hint(stroke: 1, position: CGPoint(x: 0.70, y: 0.05), angle: .pi),
            Hint(stroke: 2, position: CGPoint(x: 0.20, y: 0.05), angle: .pi / 2),
        ],
        "8": [ Hint(stroke: 1, position: CGPoint(x: 0.50, y: 0.05), angle: .pi) ],
    ]
}
