import SwiftUI

// MARK: - ProgressView

/// Displays per-category completion stats in a simple card layout.
struct ProgressView: View {

    @EnvironmentObject var progressStore : ProgressStore
    @EnvironmentObject var appSettings   : AppSettings
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            ChalkboardBackground()

            VStack(spacing: 28) {
                // Header
                HStack {
                    Button(action: { dismiss() }) {
                        Label(appSettings.string("back"), systemImage: "chevron.left")
                            .font(.custom("Chalkduster", size: 20))
                            .foregroundColor(.white)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 10)
                            .background(Color.white.opacity(0.15))
                            .cornerRadius(12)
                    }
                    Spacer()
                    Text(appSettings.string("progress"))
                        .font(.custom("Chalkduster", size: 34))
                        .foregroundColor(.white)
                    Spacer()
                    // Spacer mirror for centering
                    Color.clear.frame(width: 90, height: 44)
                }
                .padding(.horizontal, 28)
                .padding(.top, 10)

                // Category cards
                LazyVGrid(
                    columns: [GridItem(.flexible()), GridItem(.flexible())],
                    spacing: 24
                ) {
                    ForEach(CharacterCategory.allCases) { category in
                        ProgressCard(
                            category : category,
                            progress : progressStore.progress(for: category),
                            label    : appSettings.string(category.localisationKey)
                        )
                    }
                }
                .padding(.horizontal, 36)

                Spacer()
            }
        }
        .navigationBarHidden(true)
    }
}

// MARK: - ProgressCard

private struct ProgressCard: View {
    let category : CharacterCategory
    let progress : (completed: Int, total: Int)
    let label    : String

    private var fraction: CGFloat {
        progress.total == 0 ? 0 : CGFloat(progress.completed) / CGFloat(progress.total)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(category.emoji)
                    .font(.system(size: 40))
                Spacer()
                Text("\(progress.completed)/\(progress.total)")
                    .font(.custom("Chalkduster", size: 20))
                    .foregroundColor(.white)
            }

            Text(label)
                .font(.custom("Chalkduster", size: 18))
                .foregroundColor(.white.opacity(0.85))

            // Progress bar
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color.white.opacity(0.18))
                    RoundedRectangle(cornerRadius: 6)
                        .fill(fraction >= 1 ? Color.green : Color.yellow)
                        .frame(width: geo.size.width * fraction)
                        .animation(.easeOut(duration: 0.6), value: fraction)
                }
            }
            .frame(height: 14)

            if fraction >= 1 {
                HStack(spacing: 6) {
                    Image(systemName: "star.fill")
                        .foregroundColor(.yellow)
                    Text("Complete!")
                        .font(.custom("Chalkduster", size: 16))
                        .foregroundColor(.yellow)
                }
            }
        }
        .padding(22)
        .background(
            RoundedRectangle(cornerRadius: 22)
                .fill(Color.white.opacity(0.10))
                .overlay(
                    RoundedRectangle(cornerRadius: 22)
                        .stroke(Color.white.opacity(0.25), lineWidth: 1.5)
                )
        )
    }
}

// MARK: - Preview

#Preview {
    ProgressView()
        .environmentObject(ProgressStore())
        .environmentObject(AppSettings())
}
