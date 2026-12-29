import LocalAuthentication

/// Asks for Face ID, Touch ID or the passcode before a transaction is signed.
enum UserPresence {
    /// Returns false when the user cancels or fails. A device with no passcode has nothing to ask for,
    /// so the confirmation alert shown before signing is its only check.
    static func confirm(reason: String) async -> Bool {
        let context = LAContext()
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: nil) else { return true }
        return (try? await context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason)) ?? false
    }
}
