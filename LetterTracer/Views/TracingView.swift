import SwiftUI
import PencilKit

// MARK: - TracingView

/// The core tracing screen.
/// Shows a large character with a dotted guide path and a PencilKit overlay.
/// After each pencil stroke, the drawing is evaluated for coverage against the guide path.
struct TracingView: View {

    let characters : [TracingCharacter]
    @State var currentIndex: Int

    @EnvironmentObject var progressStore : ProgressStore
    @EnvironmentObject var appSettings   : AppSettings
    @Environment(\.dismiss) private var dismiss

    // Tracing state
    @State private var drawing      = PKDrawing()
    @State private var guidePoints  : [CGPoint] = []
    @State private var coverage     : CGFloat   = 0
    @State private var isCompleted  = false
    @State private var showCongrats = false

    // Canvas frame captured via GeometryReader
    @State private var canvasRect: CGRect = .zero

    private let checker = PathAccuracyChecker()

    private var character: TracingCharacter { characters[currentIndex] }

    var body: some View {
        ZStack {
            ChalkboardBackground()

            VStack(spacing: 0) {
                topBar
                tracingCanvas
                progressBar
                bottomBar
            }

            if showCongrats {
                CongratsOverlay(
                    praiseText: praisePhrase,
                    onNext    : moveToNext,
                    onRepeat  : resetDrawing
                )
                .transition(.opacity.combined(with: .scale))
            }
        }
        .navigationBarHidden(true)
        .onAppear { resetDrawing() }
        .onChange(of: currentIndex) { _ in resetDrawing() }
    }

    // MARK: - Sub-views

    private var topBar: some View {
        HStack {
            Button(action: { dismiss() }) {
                Label(appSettings.string("back"), systemImage: "chevron.left")
                    .font(.custom("Chalkduster", size: 18))
                    .foregroundColor(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color.white.opacity(0.15))
                    .cornerRadius(10)
            }

            Spacer()

            Text(appSettings.string("tracing_instruction"))
                .font(.custom("Chalkduster", size: 22))
                .foregroundColor(.white.opacity(0.85))

            Spacer()

            // Character counter  (e.g. "3 / 26")
            Text("\(currentIndex + 1) / \(characters.count)")
                .font(.custom("Chalkduster", size: 18))
                .foregroundColor(.white.opacity(0.75))
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(Color.white.opacity(0.15))
                .cornerRadius(10)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 12)
    }

    private var tracingCanvas: some View {
        GeometryReader { geo in
            let rect = CGRect(origin: .zero, size: geo.size)

            ZStack {
                // 1. Guide path (dotted chalk outline)
                GuidepathLayer(character: character, rect: rect)

                // 2. Stroke-order arrows
                StrokeOrderLayer(character: character, rect: rect)

                // 3. PencilKit drawing canvas (transparent, on top)
                PencilCanvasView(
                    drawing: $drawing,
                    onDrawingChanged: { newDrawing in
                        evaluateCoverage(drawing: newDrawing, in: rect)
                    }
                )
            }
            .onAppear {
                canvasRect = rect
                guidePoints = TracingPathProvider.shared.samplePoints(
                    for: character.display,
                    fitting: rect
                )
            }
        }
        .padding(.horizontal, 48)
        .padding(.vertical, 12)
    }

    private var progressBar: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 6)
                    .fill(Color.white.opacity(0.18))
                RoundedRectangle(cornerRadius: 6)
                    .fill(Color.green)
                    .frame(width: geo.size.width * min(coverage, 1.0))
                    .animation(.easeOut(duration: 0.3), value: coverage)
            }
        }
        .frame(height: 12)
        .padding(.horizontal, 60)
        .padding(.bottom, 8)
    }

    private var bottomBar: some View {
        HStack(spacing: 24) {
            // ← Previous
            Button(action: moveToPrevious) {
                Image(systemName: "arrow.left.circle.fill")
                    .font(.system(size: 44))
                    .foregroundColor(currentIndex > 0 ? .white : .white.opacity(0.25))
            }
            .disabled(currentIndex == 0)

            Spacer()

            // Try Again
            Button(action: resetDrawing) {
                Label(appSettings.string("try_again"), systemImage: "arrow.counterclockwise")
                    .font(.custom("Chalkduster", size: 20))
                    .foregroundColor(.white)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(Color.orange.opacity(0.75))
                    .cornerRadius(14)
            }

            Spacer()

            // Next →
            Button(action: moveToNext) {
                Image(systemName: "arrow.right.circle.fill")
                    .font(.system(size: 44))
                    .foregroundColor(currentIndex < characters.count - 1 ? .white : .white.opacity(0.25))
            }
            .disabled(currentIndex == characters.count - 1)
        }
        .padding(.horizontal, 48)
        .padding(.bottom, 20)
        .padding(.top, 4)
    }

    // MARK: - Logic

    private func evaluateCoverage(drawing: PKDrawing, in rect: CGRect) {
        let pts = guidePoints.isEmpty
            ? TracingPathProvider.shared.samplePoints(for: character.display, fitting: rect)
            : guidePoints
        coverage = checker.coverage(drawing: drawing, guidePoints: pts)

        if checker.isSufficient(drawing: drawing, guidePoints: pts), !isCompleted {
            isCompleted = true
            progressStore.markCompleted(character)
            SoundManager.shared.playPraise(for: appSettings.language)
            withAnimation(.easeInOut(duration: 0.4)) {
                showCongrats = true
            }
        }
    }

    private func resetDrawing() {
        drawing     = PKDrawing()
        coverage    = 0
        isCompleted = false
        withAnimation { showCongrats = false }
        // Recompute guide points in case canvas rect changed
        if canvasRect != .zero {
            guidePoints = TracingPathProvider.shared.samplePoints(
                for: character.display,
                fitting: canvasRect
            )
        }
    }

    private func moveToNext() {
        guard currentIndex < characters.count - 1 else { return }
        withAnimation { showCongrats = false }
        currentIndex += 1
    }

    private func moveToPrevious() {
        guard currentIndex > 0 else { return }
        withAnimation { showCongrats = false }
        currentIndex -= 1
    }

    private var praisePhrase: String {
        appSettings.string("praise_well_done")
    }
}

// MARK: - GuidepathLayer

/// Draws the dotted character outline that the child follows with the pencil.
private struct GuidepathLayer: View {
    let character : TracingCharacter
    let rect      : CGRect

    var body: some View {
        Canvas { ctx, size in
            let r = CGRect(origin: .zero, size: size)
            guard let cgPath = TracingPathProvider.shared.path(
                for: character.display,
                fitting: r
            ) else { return }

            var path = Path(cgPath)

            // Thick white halo (for visibility on chalkboard)
            ctx.stroke(
                path,
                with: .color(.white.opacity(0.12)),
                style: StrokeStyle(lineWidth: 40, lineCap: .round, lineJoin: .round)
            )

            // Dashed chalk-white guide line
            ctx.stroke(
                path,
                with: .color(.white.opacity(0.70)),
                style: StrokeStyle(
                    lineWidth: 8,
                    lineCap: .round,
                    lineJoin: .round,
                    dash: [22, 14]
                )
            )
        }
        .allowsHitTesting(false)
    }
}

// MARK: - StrokeOrderLayer

/// Draws numbered circles at stroke-start positions to guide the child's stroke order.
private struct StrokeOrderLayer: View {
    let character : TracingCharacter
    let rect      : CGRect

    var body: some View {
        let hints = StrokeOrderLibrary.hints(for: character.display)
        Canvas { ctx, size in
            for hint in hints {
                let x = hint.position.x * size.width
                let y = hint.position.y * size.height
                let center = CGPoint(x: x, y: y)
                let radius: CGFloat = 18

                // Filled circle
                let circle = Path(ellipseIn: CGRect(
                    x: center.x - radius,
                    y: center.y - radius,
                    width: radius * 2,
                    height: radius * 2
                ))
                ctx.fill(circle, with: .color(.yellow))
                ctx.stroke(circle, with: .color(.white), lineWidth: 2)

                // Number label using an attributed string image
                let label = "\(hint.stroke)"
                let attrs: [NSAttributedString.Key: Any] = [
                    .font: UIFont.boldSystemFont(ofSize: 16),
                    .foregroundColor: UIColor.black
                ]
                let attrStr = NSAttributedString(string: label, attributes: attrs)
                let size2   = attrStr.size()
                ctx.draw(
                    Text(label)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.black),
                    at: center,
                    anchor: .center
                )
            }
        }
        .allowsHitTesting(false)
    }
}

// MARK: - Preview

#Preview {
    TracingView(
        characters : CharacterCategory.uppercaseLetters.characters,
        currentIndex: 0
    )
    .environmentObject(ProgressStore())
    .environmentObject(AppSettings())
}
