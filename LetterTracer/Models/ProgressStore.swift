import Foundation
import Combine

/// Persists the set of completed character IDs using UserDefaults.
final class ProgressStore: ObservableObject {

    @Published private(set) var completedIDs: Set<String> = []

    private let storageKey = "completedCharacterIDs"

    init() { load() }

    // MARK: - Queries

    func isCompleted(_ character: TracingCharacter) -> Bool {
        completedIDs.contains(character.id)
    }

    /// Returns (completedCount, totalCount) for the given category.
    func progress(for category: CharacterCategory) -> (completed: Int, total: Int) {
        let all = category.characters
        let done = all.filter { isCompleted($0) }.count
        return (done, all.count)
    }

    // MARK: - Mutations

    func markCompleted(_ character: TracingCharacter) {
        completedIDs.insert(character.id)
        save()
    }

    /// Wipes all stored progress. Should only be called from the parent Settings screen.
    func resetAll() {
        completedIDs.removeAll()
        UserDefaults.standard.removeObject(forKey: storageKey)
    }

    // MARK: - Persistence

    private func save() {
        UserDefaults.standard.set(Array(completedIDs), forKey: storageKey)
    }

    private func load() {
        if let saved = UserDefaults.standard.array(forKey: storageKey) as? [String] {
            completedIDs = Set(saved)
        }
    }
}
