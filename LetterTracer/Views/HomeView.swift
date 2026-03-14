import SwiftUI

// MARK: - HomeView

/// The root screen. Shows four large category buttons and a language toggle.
/// Triple-tapping the title logo reveals the parent-only Settings screen.
struct HomeView: View {

    @EnvironmentObject var progressStore : ProgressStore
    @EnvironmentObject var appSettings   : AppSettings

    @State private var showSettings   = false
    @State private var logoTapCount   = 0

    private let columns = [GridItem(.flexible()), GridItem(.flexible())]

    var body: some View {
        NavigationStack {
            ZStack {
                ChalkboardBackground()

                VStack(spacing: 36) {

                    // ── Title / logo (triple-tap → settings) ──
                    VStack(spacing: 6) {
                        Text("✏️")
                            .font(.system(size: 64))
                        Text(appSettings.string("home_title"))
                            .font(.custom("Chalkduster", size: 44))
                            .foregroundColor(.white)
                            .multilineTextAlignment(.center)
                            .shadow(color: .black.opacity(0.3), radius: 3, x: 1, y: 2)
                    }
                    .onTapGesture {
                        logoTapCount += 1
                        if logoTapCount >= 3 {
                            logoTapCount = 0
                            showSettings = true
                        }
                    }
                    // Visual hint: each tap makes the pencil emoji wiggle briefly
                    .animation(.easeInOut(duration: 0.1), value: logoTapCount)

                    // ── Language toggle ──
                    HStack(spacing: 16) {
                        ForEach(AppLanguage.allCases) { lang in
                            Button(action: { appSettings.language = lang }) {
                                Text(lang.displayName)
                                    .font(.custom("Chalkduster", size: 20))
                                    .foregroundColor(appSettings.language == lang ? .white : .white.opacity(0.45))
                                    .padding(.horizontal, 20)
                                    .padding(.vertical, 10)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12)
                                            .fill(appSettings.language == lang
                                                  ? Color.white.opacity(0.25)
                                                  : Color.clear)
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12)
                                            .stroke(Color.white.opacity(0.4), lineWidth: 1.5)
                                    )
                            }
                        }
                    }

                    // ── Category buttons ──
                    LazyVGrid(columns: columns, spacing: 28) {
                        ForEach(CharacterCategory.allCases) { category in
                            NavigationLink {
                                CategoryGridView(category: category)
                                    .environmentObject(progressStore)
                                    .environmentObject(appSettings)
                            } label: {
                                CategoryButton(
                                    category   : category,
                                    progress   : progressStore.progress(for: category),
                                    localised  : appSettings.string(category.localisationKey)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 40)
                }
                .padding(.vertical, 40)
            }
            .navigationBarHidden(true)
            .sheet(isPresented: $showSettings) {
                SettingsView()
                    .environmentObject(appSettings)
                    .environmentObject(progressStore)
            }
        }
    }
}

// MARK: - CategoryButton

private struct CategoryButton: View {
    let category  : CharacterCategory
    let progress  : (completed: Int, total: Int)
    let localised : String

    var body: some View {
        VStack(spacing: 14) {
            Text(category.emoji)
                .font(.system(size: 56))

            Text(localised)
                .font(.custom("Chalkduster", size: 20))
                .foregroundColor(.white)
                .multilineTextAlignment(.center)
                .lineLimit(2)

            // Progress pill
            HStack(spacing: 4) {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(.green)
                Text("\(progress.completed)/\(progress.total)")
                    .foregroundColor(.white.opacity(0.85))
            }
            .font(.system(size: 16, weight: .semibold))
        }
        .frame(maxWidth: .infinity, minHeight: 180)
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 24)
                .fill(Color.white.opacity(0.13))
                .overlay(
                    RoundedRectangle(cornerRadius: 24)
                        .stroke(Color.white.opacity(0.30), lineWidth: 2)
                )
        )
        .shadow(color: .black.opacity(0.25), radius: 8, x: 0, y: 4)
    }
}

// MARK: - ChalkboardBackground

/// Reusable dark-green chalkboard background view.
struct ChalkboardBackground: View {
    var body: some View {
        Color(red: 0.13, green: 0.35, blue: 0.18)
            .ignoresSafeArea()
            .overlay(
                // Subtle chalk-dust noise overlay
                GeometryReader { geo in
                    Canvas { ctx, size in
                        ctx.opacity = 0.04
                        var rng = SystemRandomNumberGenerator()
                        for _ in 0..<3000 {
                            let x = CGFloat(rng.next() % UInt64(size.width))
                            let y = CGFloat(rng.next() % UInt64(size.height))
                            let r = CGFloat(rng.next() % 3) + 1
                            ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: r, height: r)),
                                     with: .color(.white))
                        }
                    }
                }
                .ignoresSafeArea()
            )
    }
}

// MARK: - Preview

#Preview {
    HomeView()
        .environmentObject(ProgressStore())
        .environmentObject(AppSettings())
}
