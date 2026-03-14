import SwiftUI

// MARK: - CategoryGridView

/// Displays a grid of all characters in a category with completion stamps.
/// Tapping a character tile navigates to TracingView.
struct CategoryGridView: View {

    let category: CharacterCategory

    @EnvironmentObject var progressStore : ProgressStore
    @EnvironmentObject var appSettings   : AppSettings
    @Environment(\.dismiss) private var dismiss

    @State private var selectedCharacter: TracingCharacter?
    @State private var navigateToTracing = false

    // 6 columns on a standard 11" iPad, adapts naturally.
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 16), count: 6)

    var body: some View {
        ZStack {
            ChalkboardBackground()

            VStack(spacing: 20) {
                // ── Header ──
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

                    Text("\(category.emoji)  \(appSettings.string(category.localisationKey))")
                        .font(.custom("Chalkduster", size: 32))
                        .foregroundColor(.white)

                    Spacer()

                    // Progress badge
                    let (done, total) = progressStore.progress(for: category)
                    Text("\(done) / \(total)")
                        .font(.custom("Chalkduster", size: 20))
                        .foregroundColor(.white.opacity(0.85))
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .background(Color.white.opacity(0.15))
                        .cornerRadius(12)
                }
                .padding(.horizontal, 28)
                .padding(.top, 10)

                // ── Character grid ──
                ScrollView {
                    LazyVGrid(columns: columns, spacing: 20) {
                        ForEach(category.characters) { character in
                            CharacterTile(
                                character  : character,
                                completed  : progressStore.isCompleted(character)
                            )
                            .onTapGesture {
                                selectedCharacter = character
                                navigateToTracing = true
                            }
                        }
                    }
                    .padding(.horizontal, 28)
                    .padding(.bottom, 28)
                }
            }
        }
        .navigationBarHidden(true)
        .navigationDestination(isPresented: $navigateToTracing) {
            if let char = selectedCharacter {
                TracingView(
                    characters : category.characters,
                    startIndex : category.characters.firstIndex(of: char) ?? 0
                )
                .environmentObject(progressStore)
                .environmentObject(appSettings)
            }
        }
    }
}

// MARK: - CharacterTile

private struct CharacterTile: View {
    let character : TracingCharacter
    let completed : Bool

    var body: some View {
        ZStack(alignment: .topTrailing) {
            // Card
            Text(character.display)
                .font(.custom("Chalkduster", size: character.display.count > 1 ? 26 : 40))
                .foregroundColor(.white)
                .frame(width: 90, height: 90)
                .background(
                    RoundedRectangle(cornerRadius: 18)
                        .fill(completed
                              ? Color.green.opacity(0.35)
                              : Color.white.opacity(0.12))
                        .overlay(
                            RoundedRectangle(cornerRadius: 18)
                                .stroke(Color.white.opacity(completed ? 0.6 : 0.25), lineWidth: 2)
                        )
                )
                .shadow(color: .black.opacity(0.2), radius: 5, x: 0, y: 3)

            // Completion stamp
            if completed {
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 24))
                    .foregroundColor(.green)
                    .background(Circle().fill(Color.white).frame(width: 22, height: 22))
                    .offset(x: 6, y: -6)
            }
        }
    }
}

// MARK: - Preview

#Preview {
    CategoryGridView(category: .uppercaseLetters)
        .environmentObject(ProgressStore())
        .environmentObject(AppSettings())
}
