import Foundation
import Security
import Web3Core
import web3swift

enum WalletError: LocalizedError, Equatable {
    case invalidPhrase
    case invalidPrivateKey
    case noWallet
    case damagedWallet
    case randomnessUnavailable
    case signingFailed

    var errorDescription: String? {
        switch self {
        case .invalidPhrase:
            return "That isn't a valid recovery phrase. Check the spelling and order of every word."
        case .invalidPrivateKey:
            return "That isn't a valid private key. It should be 64 characters, using 0-9 and a-f."
        case .noWallet:
            return "There is no wallet on this device yet."
        case .damagedWallet:
            return "The saved wallet can't be read. Import it again with your recovery phrase."
        case .randomnessUnavailable:
            return "Your device couldn't create a secure wallet. Please try again."
        case .signingFailed:
            return "The transaction couldn't be signed."
        }
    }
}

/// Creates, imports and signs with the one wallet the app holds.
///
/// Only an encrypted keystore and its random password are saved, both in the Keychain. The recovery
/// phrase is returned once, when the wallet is created, and is never stored.
final class WalletService {
    static let shared = WalletService(store: KeychainStore())

    private enum Key {
        static let keystore = "keystore"
        static let password = "keystorePassword"
        static let kind = "keystoreKind"
        static let address = "address"
    }

    private enum Kind: String {
        case phrase
        case privateKey
    }

    private let store: SecureStore

    init(store: SecureStore) {
        self.store = store
    }

    /// The checksummed address of the saved wallet, or nil when there is none.
    var address: String? {
        guard let data = try? store.data(for: Key.address) else { return nil }
        return String(data: data, encoding: .utf8)
    }

    // MARK: Create and import

    /// Creates a wallet and returns its 12-word recovery phrase, which the caller must show to the user.
    func createWallet() throws -> String {
        guard let phrase = try BIP39.generateMnemonics(bitsOfEntropy: 128) else {
            throw WalletError.randomnessUnavailable
        }
        try importWallet(phrase: phrase)
        return phrase
    }

    func importWallet(phrase: String) throws {
        let words = Self.normalizedWords(in: phrase)
        guard BIP39.mnemonicsToEntropy(words) != nil else { throw WalletError.invalidPhrase }

        let password = try Self.randomPassword()
        guard let keystore = try BIP32Keystore(mnemonicsPhrase: words, password: password),
              let address = keystore.addresses?.first else {
            throw WalletError.invalidPhrase
        }
        try save(JSONEncoder().encode(keystore.keystoreParams), kind: .phrase, password: password, address: address)
    }

    func importWallet(privateKey: String) throws {
        guard let key = Self.privateKeyData(from: privateKey) else { throw WalletError.invalidPrivateKey }

        let password = try Self.randomPassword()
        guard let keystore = try? EthereumKeystoreV3(privateKey: key, password: password),
              let address = keystore.addresses?.first else {
            throw WalletError.invalidPrivateKey
        }
        try save(JSONEncoder().encode(keystore.keystoreParams), kind: .privateKey, password: password, address: address)
    }

    func removeWallet() throws {
        for key in [Key.address, Key.keystore, Key.password, Key.kind] {
            try store.remove(key)
        }
    }

    // MARK: Sign

    func sign(_ transaction: inout CodableTransaction) throws {
        guard let address = address.flatMap({ EthereumAddress($0) }) else { throw WalletError.noWallet }
        guard let password = try store.data(for: Key.password).flatMap({ String(data: $0, encoding: .utf8) }) else {
            throw WalletError.damagedWallet
        }
        do {
            try Web3Signer.signTX(transaction: &transaction, keystore: loadKeystore(), account: address, password: password)
        } catch let error as WalletError {
            throw error
        } catch {
            throw WalletError.signingFailed
        }
    }

    // MARK: Migration

    /// Version 1.0 kept the recovery phrase, private key and password in `UserDefaults`. Nothing reads
    /// them any more, so remove them from devices that ran it.
    static func eraseLegacySecrets(from defaults: UserDefaults = .standard) {
        for key in ["userId", "password", "secretKey", "privateKey"] {
            defaults.removeObject(forKey: key)
        }
    }

    // MARK: Helpers

    private func save(_ keystore: Data, kind: Kind, password: String, address: EthereumAddress) throws {
        // The address goes last: it marks the wallet as complete.
        try store.remove(Key.address)
        try store.set(Data(password.utf8), for: Key.password)
        try store.set(Data(kind.rawValue.utf8), for: Key.kind)
        try store.set(keystore, for: Key.keystore)
        try store.set(Data(address.address.utf8), for: Key.address)
    }

    private func loadKeystore() throws -> AbstractKeystore {
        guard let data = try store.data(for: Key.keystore),
              let kind = try store.data(for: Key.kind)
                .flatMap({ String(data: $0, encoding: .utf8) })
                .flatMap(Kind.init(rawValue:)) else {
            throw WalletError.damagedWallet
        }
        let keystore: AbstractKeystore?
        switch kind {
        case .phrase: keystore = BIP32Keystore(data)
        case .privateKey: keystore = EthereumKeystoreV3(data)
        }
        guard let keystore = keystore else { throw WalletError.damagedWallet }
        return keystore
    }

    /// Pasted phrases often carry line breaks, double spaces or a capital first letter.
    static func normalizedWords(in phrase: String) -> [String] {
        phrase.lowercased().split(whereSeparator: \.isWhitespace).map(String.init)
    }

    static func privateKeyData(from text: String) -> Data? {
        var hex = text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if hex.hasPrefix("0x") { hex.removeFirst(2) }
        guard hex.count == 64, hex.allSatisfy({ $0.isASCII && $0.isHexDigit }) else { return nil }
        return Data.fromHex(hex)
    }

    private static func randomPassword() throws -> String {
        var bytes = [UInt8](repeating: 0, count: 32)
        guard SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes) == errSecSuccess else {
            throw WalletError.randomnessUnavailable
        }
        return Data(bytes).base64EncodedString()
    }
}
