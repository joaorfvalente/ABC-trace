import UIKit
import PencilKit

/// Compares a PencilKit drawing against a set of pre-sampled guide points
/// and returns a coverage fraction (0.0 – 1.0).
///
/// Design notes:
/// - Tolerance is generous (30 pt) because the target age group is 3–5 years.
/// - Coverage threshold of 0.65 (65 %) means the child does not need to be perfect.
final class PathAccuracyChecker {

    // MARK: - Configuration

    /// Points within this distance (in screen points) of a guide waypoint count as "covered".
    let toleranceDistance: CGFloat = 30.0

    /// Fraction of guide waypoints that must be covered before a trace is considered complete.
    let coverageThreshold: CGFloat = 0.65

    // MARK: - Public API

    /// Returns `true` when the drawing covers enough of the guide path.
    func isSufficient(drawing: PKDrawing, guidePoints: [CGPoint]) -> Bool {
        coverage(drawing: drawing, guidePoints: guidePoints) >= coverageThreshold
    }

    /// Returns the fraction of guide points covered by the drawing (0.0 – 1.0).
    func coverage(drawing: PKDrawing, guidePoints: [CGPoint]) -> CGFloat {
        guard !guidePoints.isEmpty else { return 0 }
        let drawnPts = drawnPoints(from: drawing)
        guard !drawnPts.isEmpty else { return 0 }

        let covered = guidePoints.filter { guide in
            drawnPts.contains { drawn in dist(guide, drawn) <= toleranceDistance }
        }.count

        return CGFloat(covered) / CGFloat(guidePoints.count)
    }

    // MARK: - Private

    private func drawnPoints(from drawing: PKDrawing) -> [CGPoint] {
        drawing.strokes.flatMap { stroke -> [CGPoint] in
            (0..<stroke.path.count).map { stroke.path[$0].location }
        }
    }

    private func dist(_ a: CGPoint, _ b: CGPoint) -> CGFloat {
        hypot(a.x - b.x, a.y - b.y)
    }
}
