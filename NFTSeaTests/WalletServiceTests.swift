import BigInt
import Foundation
import Testing
import Web3Core
@testable import NFTSea

final class MemoryStore: SecureStore {
    var items: [String: Data] = [:]
    func data(for key: String) throws -> Data? { items[key] }
    func set(_ data: Data, for key: String) throws { items[key] = data }
    func remove(_ key: String) throws { items[key] = nil }
}

/// A public test vector used by every Ethereum toolchain. Never send real funds to it.
enum Vector {
    static let phrase = "test test test test test test test test test test test junk"
    static let privateKey = "ac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80"
    static let address = "0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266"
}

struct WalletServiceTests {
    private let store = MemoryStore()
    private var wallet: WalletService { WalletService(store: store) }

    @Test func aKnownPhraseGivesItsKnownAddress() throws {
        try wallet.importWallet(phrase: Vector.phrase)
        #expect(wallet.address == Vector.address)
    }

    @Test(arguments: [Vector.privateKey, "0x" + Vector.privateKey, " 0X\(Vector.privateKey.uppercased())\n"])
    func aPrivateKeyIsAcceptedInItsCommonForms(key: String) throws {
        try wallet.importWallet(privateKey: key)
        #expect(wallet.address == Vector.address)
    }

    @Test func aMessyPhraseIsAccepted() throws {
        let messy = "  Test test  test\ntest test test\ttest test test test test Junk \n"
        try wallet.importWallet(phrase: messy)
        #expect(wallet.address == Vector.address)
    }

    @Test(arguments: [
        "", "test", "not a real phrase at all",
        // Real words with a wrong checksum.
        "test test test test test test test test test test test test",
        "test test test test test test test test test test test zzzz",
    ])
    func anInvalidPhraseIsRefusedAndNothingIsSaved(phrase: String) {
        #expect(throws: WalletError.invalidPhrase) { try wallet.importWallet(phrase: phrase) }
        #expect(store.items.isEmpty)
    }

    @Test(arguments: ["", "0x", "abc", String(repeating: "g", count: 64), String(repeating: "0", count: 64), Vector.privateKey + "00"])
    func anInvalidPrivateKeyIsRefusedAndNothingIsSaved(key: String) {
        #expect(throws: WalletError.invalidPrivateKey) { try wallet.importWallet(privateKey: key) }
        #expect(store.items.isEmpty)
    }

    @Test func aNewWalletCanBeRestoredFromItsPhrase() throws {
        let phrase = try wallet.createWallet()
        #expect(phrase.split(separator: " ").count == 12)

        let restored = WalletService(store: MemoryStore())
        try restored.importWallet(phrase: phrase)
        #expect(restored.address == wallet.address)
    }

    @Test func newWalletsDiffer() throws {
        #expect(try wallet.createWallet() != wallet.createWallet())
    }

    @Test func neitherThePhraseNorTheKeyIsStored() throws {
        try wallet.importWallet(phrase: Vector.phrase)
        try expectNoSecrets()
        try wallet.importWallet(privateKey: Vector.privateKey)
        try expectNoSecrets()
    }

    private func expectNoSecrets() throws {
        #expect(!store.items.isEmpty)
        for (key, data) in store.items {
            let text = try #require(String(data: data, encoding: .utf8)).lowercased()
            #expect(!text.contains("junk"), "\(key) holds the phrase")
            #expect(!text.contains(Vector.privateKey), "\(key) holds the private key")
        }
    }

    @Test(arguments: [true, false])
    func aSignatureRecoversToTheWalletAddress(fromPhrase: Bool) throws {
        if fromPhrase {
            try wallet.importWallet(phrase: Vector.phrase)
        } else {
            try wallet.importWallet(privateKey: Vector.privateKey)
        }
        var transaction = CodableTransaction(
            type: .eip1559, to: try #require(EthereumAddress(Vector.address)), nonce: 0, chainID: 11_155_111,
            gasLimit: 21_000, maxFeePerGas: 10, maxPriorityFeePerGas: 1
        )
        // A new service proves the wallet is read back from storage.
        try WalletService(store: store).sign(&transaction)
        #expect(transaction.sender?.address == Vector.address)
    }

    @Test func removingTheWalletLeavesNothingBehind() throws {
        try wallet.importWallet(phrase: Vector.phrase)
        try wallet.removeWallet()
        #expect(store.items.isEmpty)
        #expect(wallet.address == nil)

        var transaction = CodableTransaction(to: try #require(EthereumAddress(Vector.address)))
        #expect(throws: WalletError.noWallet) { try wallet.sign(&transaction) }
    }

    @Test func secretsSavedByVersionOneAreErased() throws {
        let defaults = try #require(UserDefaults(suiteName: "legacy-test"))
        defer { defaults.removePersistentDomain(forName: "legacy-test") }
        for key in ["userId", "password", "secretKey", "privateKey"] { defaults.set("secret", forKey: key) }
        defaults.set("Rony", forKey: "displayName")

        WalletService.eraseLegacySecrets(from: defaults)

        for key in ["userId", "password", "secretKey", "privateKey"] { #expect(defaults.string(forKey: key) == nil) }
        #expect(defaults.string(forKey: "displayName") == "Rony")
    }
}

struct KeychainStoreTests {
    @Test func itemsCanBeSavedReplacedAndRemoved() throws {
        let store = KeychainStore(service: "com.ron.NFTSea.tests.\(UUID().uuidString)")
        #expect(try store.data(for: "key") == nil)
        try store.set(Data("one".utf8), for: "key")
        try store.set(Data("two".utf8), for: "key")
        #expect(try store.data(for: "key") == Data("two".utf8))
        try store.remove("key")
        try store.remove("key")
        #expect(try store.data(for: "key") == nil)
    }
}
