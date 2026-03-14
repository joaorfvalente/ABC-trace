import SwiftUI

// MARK: - CongratsOverlay

/// Full-screen overlay shown when the child successfully completes a tracing.
/// Shows animated stars, falling confetti, a praise message, and a "Next" button.
struct CongratsOverlay: View {

    let praiseText: String
    let onNext    : () -> Void
    let onRepeat  : () -> Void

    @State private var scaleStars: Bool = false
    @State private var showContent: Bool = false

    var body: some View {
        ZStack {
            // Semi-transparent dim
            Color.black.opacity(0.45)
                .ignoresSafeArea()

            // Confetti layer (behind content)
            ConfettiView()
                .ignoresSafeArea()

            // Celebration card
            VStack(spacing: 28) {

                Text("⭐️ ⭐️ ⭐️")
                    .font(.system(size: 72))
                    .scaleEffect(scaleStars ? 1.25 : 0.85)
                    .animation(
                        .easeInOut(duration: 0.55)
                        .repeatCount(5, autoreverses: true),
                        value: scaleStars
                    )

                Text(praiseText)
                    .font(.custom("Chalkduster", size: 44))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                    .shadow(color: .black.opacity(0.4), radius: 3, x: 1, y: 2)

                HStack(spacing: 24) {
                    // Try Again
                    Button(action: onRepeat) {
                        Label("Try Again", systemImage: "arrow.counterclockwise")
                            .font(.custom("Chalkduster", size: 22))
                            .foregroundColor(.white)
                            .padding(.horizontal, 28)
                            .padding(.vertical, 14)
                            .background(Color.orange)
                            .cornerRadius(18)
                    }

                    // Next character
                    Button(action: onNext) {
                        Label("Next →", systemImage: "arrow.right.circle.fill")
                            .font(.custom("Chalkduster", size: 22))
                            .foregroundColor(.white)
                            .padding(.horizontal, 28)
                            .padding(.vertical, 14)
                            .background(Color.green)
                            .cornerRadius(18)
                    }
                }
            }
            .padding(44)
            .background(
                RoundedRectangle(cornerRadius: 30)
                    .fill(Color(red: 0.18, green: 0.40, blue: 0.18).opacity(0.92))
                    .shadow(color: .black.opacity(0.5), radius: 20)
            )
            .scaleEffect(showContent ? 1.0 : 0.5)
            .opacity(showContent ? 1.0 : 0.0)
            .animation(.spring(response: 0.5, dampingFraction: 0.65), value: showContent)
        }
        .onAppear {
            showContent = true
            scaleStars  = true
        }
    }
}

// MARK: - ConfettiView

/// Simple particle rain using SwiftUI animations.
private struct ConfettiView: View {

    private struct Particle: Identifiable {
        let id    = UUID()
        let x     : CGFloat
        let color : Color
        let size  : CGFloat
        let delay : Double
        let spin  : Double
    }

    private let particles: [Particle]

    private static let colors: [Color] = [
        .red, .yellow, .blue, .green, .orange, .purple, .pink, .cyan, .mint
    ]

    init() {
        particles = (0..<70).map { _ in
            Particle(
                x    : CGFloat.random(in: 0...1),
                color: Self.colors.randomElement()!,
                size : CGFloat.random(in: 8...16),
                delay: Double.random(in: 0...0.8),
                spin : Double.random(in: 180...540)
            )
        }
    }

    @State private var fall = false

    var body: some View {
        GeometryReader { geo in
            ForEach(particles) { p in
                RoundedRectangle(cornerRadius: 3)
                    .fill(p.color)
                    .frame(width: p.size, height: p.size * 0.55)
                    .rotationEffect(.degrees(fall ? p.spin : 0))
                    .position(
                        x: p.x * geo.size.width,
                        y: fall ? geo.size.height + 30 : -20
                    )
                    .animation(
                        .linear(duration: Double.random(in: 2.5...4.5))
                        .delay(p.delay),
                        value: fall
                    )
            }
        }
        .allowsHitTesting(false)
        .onAppear { fall = true }
    }
}
