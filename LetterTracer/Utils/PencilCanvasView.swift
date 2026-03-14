import SwiftUI
import PencilKit

/// A SwiftUI wrapper around `PKCanvasView`.
///
/// - Apple Pencil only (finger drawing disabled via `.pencilOnly` policy).
/// - Transparent background so the guide-path layer beneath shows through.
/// - Uses a thick `.marker` ink in a bright colour that looks like chalk/crayon on the chalkboard.
struct PencilCanvasView: UIViewRepresentable {

    @Binding var drawing: PKDrawing
    var inkColor: UIColor = UIColor(red: 1.0, green: 0.85, blue: 0.2, alpha: 1) // chalk-yellow
    var inkWidth: CGFloat = 18
    var onDrawingChanged: ((PKDrawing) -> Void)?

    // MARK: UIViewRepresentable

    func makeUIView(context: Context) -> PKCanvasView {
        let canvas = PKCanvasView()
        canvas.drawingPolicy  = .pencilOnly
        canvas.backgroundColor = .clear
        canvas.isOpaque        = false
        canvas.tool            = PKInkingTool(.marker, color: inkColor, width: inkWidth)
        canvas.drawing         = drawing
        canvas.delegate        = context.coordinator
        return canvas
    }

    func updateUIView(_ uiView: PKCanvasView, context: Context) {
        // Only update when the binding changed externally (e.g. "Try Again" reset).
        if uiView.drawing != drawing {
            uiView.drawing = drawing
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    // MARK: Coordinator

    final class Coordinator: NSObject, PKCanvasViewDelegate {
        private var parent: PencilCanvasView

        init(_ parent: PencilCanvasView) { self.parent = parent }

        func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
            parent.drawing = canvasView.drawing
            parent.onDrawingChanged?(canvasView.drawing)
        }
    }
}
