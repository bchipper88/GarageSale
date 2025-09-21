import Foundation

@MainActor
final class SupabaseAuthService: ObservableObject {
    @Published private(set) var userId: String?

    private let userDefaultsKey = "com.garagesale.supabase.user-id"
    private let userDefaults: UserDefaults

    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
        bootstrapUserIdentifier()
    }

    func signOut() {
        userDefaults.removeObject(forKey: userDefaultsKey)
        userId = nil
    }

    func ensureSignedIn() {
        if userId == nil {
            bootstrapUserIdentifier()
        }
    }

    private func bootstrapUserIdentifier() {
        if let storedId = userDefaults.string(forKey: userDefaultsKey) {
            userId = storedId
            return
        }

        let generatedId = UUID().uuidString
        userDefaults.set(generatedId, forKey: userDefaultsKey)
        userId = generatedId
    }
}
