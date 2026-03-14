import SwiftUI

// MARK: - SettingsView

/// Parent-only settings screen. Accessible via a triple-tap on the logo in HomeView.
/// Provides language switching, sound toggle, and a guarded progress reset.
struct SettingsView: View {

    @EnvironmentObject var appSettings   : AppSettings
    @EnvironmentObject var progressStore : ProgressStore
    @Environment(\.dismiss) private var dismiss

    @State private var showResetConfirm = false
    @State private var resetComplete    = false

    var body: some View {
        ZStack {
            ChalkboardBackground()

            VStack(spacing: 0) {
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
                    Text(appSettings.string("settings_title"))
                        .font(.custom("Chalkduster", size: 30))
                        .foregroundColor(.white)
                    Spacer()
                    Color.clear.frame(width: 90, height: 44)
                }
                .padding(.horizontal, 28)
                .padding(.vertical, 16)

                ScrollView {
                    VStack(spacing: 24) {
                        // ── Language ──
                        settingsCard(title: appSettings.string("settings_language")) {
                            HStack(spacing: 20) {
                                ForEach(AppLanguage.allCases) { lang in
                                    Button(action: { appSettings.language = lang }) {
                                        Text(lang.displayName)
                                            .font(.custom("Chalkduster", size: 22))
                                            .foregroundColor(.white)
                                            .frame(minWidth: 120, minHeight: 60)
                                            .background(
                                                RoundedRectangle(cornerRadius: 14)
                                                    .fill(appSettings.language == lang
                                                          ? Color.green.opacity(0.5)
                                                          : Color.white.opacity(0.12))
                                                    .overlay(
                                                        RoundedRectangle(cornerRadius: 14)
                                                            .stroke(Color.white.opacity(0.35), lineWidth: 2)
                                                    )
                                            )
                                    }
                                }
                            }
                        }

                        // ── Sound ──
                        settingsCard(title: appSettings.string("settings_sound")) {
                            Toggle(isOn: $appSettings.soundEnabled) {
                                Label(
                                    appSettings.soundEnabled
                                        ? "🔊 On"
                                        : "🔇 Off",
                                    systemImage: appSettings.soundEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill"
                                )
                                .font(.custom("Chalkduster", size: 20))
                                .foregroundColor(.white)
                            }
                            .toggleStyle(SwitchToggleStyle(tint: .green))
                            .onChange(of: appSettings.soundEnabled) { enabled in
                                SoundManager.shared.configure(soundEnabled: enabled)
                            }
                        }

                        // ── Progress ──
                        settingsCard(title: appSettings.string("settings_reset_progress")) {
                            VStack(spacing: 14) {
                                // Summary
                                HStack {
                                    ForEach(CharacterCategory.allCases) { cat in
                                        let p = progressStore.progress(for: cat)
                                        VStack(spacing: 4) {
                                            Text(cat.emoji).font(.system(size: 28))
                                            Text("\(p.completed)/\(p.total)")
                                                .font(.system(size: 14, weight: .semibold))
                                                .foregroundColor(.white.opacity(0.8))
                                        }
                                        .frame(maxWidth: .infinity)
                                    }
                                }

                                if resetComplete {
                                    Text("✅ " + appSettings.string("settings_reset_done"))
                                        .font(.custom("Chalkduster", size: 18))
                                        .foregroundColor(.green)
                                        .transition(.opacity)
                                } else {
                                    Button(action: { showResetConfirm = true }) {
                                        Text(appSettings.string("settings_reset_progress"))
                                            .font(.custom("Chalkduster", size: 20))
                                            .foregroundColor(.white)
                                            .frame(maxWidth: .infinity, minHeight: 54)
                                            .background(Color.red.opacity(0.65))
                                            .cornerRadius(14)
                                    }
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 36)
                    .padding(.bottom, 40)
                }
            }
        }
        .navigationBarHidden(true)
        .alert(
            appSettings.string("settings_confirm_reset"),
            isPresented: $showResetConfirm
        ) {
            Button(appSettings.string("settings_reset_confirm"), role: .destructive) {
                progressStore.resetAll()
                withAnimation { resetComplete = true }
                DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                    withAnimation { resetComplete = false }
                }
            }
            Button(appSettings.string("settings_cancel"), role: .cancel) {}
        }
    }

    // MARK: - Helpers

    @ViewBuilder
    private func settingsCard<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(title)
                .font(.custom("Chalkduster", size: 22))
                .foregroundColor(.white.opacity(0.70))

            content()
        }
        .padding(24)
        .background(
            RoundedRectangle(cornerRadius: 22)
                .fill(Color.white.opacity(0.10))
                .overlay(
                    RoundedRectangle(cornerRadius: 22)
                        .stroke(Color.white.opacity(0.22), lineWidth: 1.5)
                )
        )
    }
}

// MARK: - Preview

#Preview {
    SettingsView()
        .environmentObject(AppSettings())
        .environmentObject(ProgressStore())
}
