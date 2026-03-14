import SwiftUI

@main
struct LetterTracerApp: App {

    @StateObject private var progressStore = ProgressStore()
    @StateObject private var appSettings   = AppSettings()

    var body: some Scene {
        WindowGroup {
            HomeView()
                .environmentObject(progressStore)
                .environmentObject(appSettings)
                .onAppear {
                    // Sync SoundManager with persisted user preference on launch.
                    SoundManager.shared.configure(soundEnabled: appSettings.soundEnabled)
                }
        }
    }
}
