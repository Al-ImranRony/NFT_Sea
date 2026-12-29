import FirebaseFirestore
import Foundation
import os

/// The display name shown on the profile. It is kept on the device and copied to Firestore when the
/// project's security rules allow it. Only the public address and the name are ever sent.
final class ProfileStore {
    static let shared = ProfileStore()

    private let defaults = UserDefaults.standard
    private let key = "displayName"
    private let log = Logger(subsystem: "com.ron.NFTSea", category: "profile")

    var displayName: String {
        defaults.string(forKey: key) ?? "Unnamed collector"
    }

    func save(name: String, for address: String) {
        defaults.set(name, forKey: key)
        Firestore.firestore().collection("users").document(address).setData(["name": name], merge: true) { [log] error in
            if let error = error { log.notice("Profile not synced: \(error.localizedDescription, privacy: .public)") }
        }
    }

    func reset() {
        defaults.removeObject(forKey: key)
    }
}
