import BigInt
import Foundation
import Testing
import Web3Core
@testable import NFTSea

/// Answers JSON-RPC calls from a closure instead of the network.
final class StubNode: URLProtocol {
    typealias Handler = (_ method: String, _ params: [Any]) throws -> Any
    nonisolated(unsafe) static var handlers: [String: Handler] = [:]
    static let lock = NSLock()

    static func session(for url: URL, _ handler: @escaping Handler) -> URLSession {
        lock.withLock { handlers[url.host!] = handler }
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubNode.self]
        return URLSession(configuration: configuration)
    }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func stopLoading() {}

    override func startLoading() {
        do {
            let handler = Self.lock.withLock { Self.handlers[request.url!.host!]! }
            let stream = request.httpBodyStream!
            stream.open()
            let body = try JSONSerialization.jsonObject(with: stream) as! [String: Any]
            let answer = try handler(body["method"] as! String, body["params"] as! [Any])
            let data: Data
            if let raw = answer as? Data {
                data = raw
            } else if let error = answer as? RPCFailure {
                data = try JSONSerialization.data(withJSONObject: ["id": 1, "error": ["code": -32000, "message": error.message]])
            } else {
                data = try JSONSerialization.data(withJSONObject: ["id": 1, "result": answer])
            }
            client?.urlProtocol(self, didReceive: HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }
}

struct RPCFailure { let message: String }

private func word(_ value: Int) -> String { String(format: "%064x", value) }

/// ABI encoding of one string return value.
private func abi(_ text: String) -> String {
    let bytes = Data(text.utf8)
    let padding = Data(count: (32 - bytes.count % 32) % 32)
    return "0x" + word(32) + word(bytes.count) + (bytes + padding).map { String(format: "%02x", $0) }.joined()
}

struct ChainTests {
    private let url = URL(string: "https://\(UUID().uuidString.lowercased()).test")!
    private let contractAddress = "0x5FbDB2315678afecb367f032d93F642f64180aa3"

    private func contract(deployed: Bool = true, _ handler: @escaping StubNode.Handler) -> NFTSeaContract {
        let config = ChainConfig(name: "Test", chainID: 31337, rpcURL: url, contractAddress: deployed ? contractAddress : nil)
        return NFTSeaContract(config: config, session: StubNode.session(for: url, handler))
    }

    private func selector(_ params: [Any]) -> String {
        String(((params[0] as? [String: Any])?["data"] as? String ?? "").prefix(10))
    }

    // MARK: Reading

    @Test func ownedTokensComeNewestFirstWithTheirMetadata() async throws {
        let good = try NFTMetadata(name: "Wave").tokenURI()
        let tokens = try await contract { _, params in
            let data = (params[0] as! [String: Any])["data"] as! String
            switch String(data.prefix(10)) {
            case "0x70a08231": return "0x" + word(2) // balanceOf
            case "0x2f745c59": return data.hasSuffix(word(0)) ? "0x" + word(5) : "0x" + word(9) // tokenOfOwnerByIndex
            case "0xc87b56dd": return data.hasSuffix(word(9)) ? abi(good) : abi("ipfs://whatever") // tokenURI
            default: return RPCFailure(message: "unexpected \(data)")
            }
        }.tokens(ownedBy: Vector.address)

        #expect(tokens.map(\.id) == [9, 5])
        #expect(tokens.map(\.title) == ["Wave #9", "NFT Sea #5"])
    }

    @Test func aWalletWithNoTokensGivesAnEmptyList() async throws {
        let tokens = try await contract { _, _ in "0x" + word(0) }.tokens(ownedBy: Vector.address)
        #expect(tokens.isEmpty)
    }

    @Test func readingBeforeTheContractIsDeployedExplainsWhy() async {
        await #expect(throws: ContractError.notDeployed(network: "Test")) {
            try await contract(deployed: false) { _, _ in "0x" }.latestTokens()
        }
    }

    @Test func anAddressWithoutTheContractIsAnErrorNotAnEmptyList() async {
        await #expect(throws: ContractError.badResponse) {
            try await contract { _, _ in "0x" }.latestTokens()
        }
    }

    @Test func networkProblemsBecomeReadableErrors() async {
        await #expect(throws: RPCError.offline) {
            try await contract { _, _ in throw URLError(.notConnectedToInternet) }.latestTokens()
        }
        await #expect(throws: RPCError.badResponse) {
            try await contract { _, _ in Data("<html>".utf8) }.latestTokens()
        }
        await #expect(throws: RPCError.server("rate limited")) {
            try await contract { _, _ in RPCFailure(message: "rate limited") }.latestTokens()
        }
    }

    // MARK: Minting

    private func node(chainID: Int = 31337, balance: String = "0xde0b6b3a7640000") -> StubNode.Handler {
        { method, _ in
            switch method {
            case "eth_chainId": return "0x" + String(chainID, radix: 16)
            case "eth_getTransactionCount": return "0x7"
            case "eth_maxPriorityFeePerGas": return "0x1"
            case "eth_gasPrice": return "0xa"
            case "eth_getBalance": return balance
            case "eth_estimateGas": return "0x186a0"
            default: return RPCFailure(message: "unexpected \(method)")
            }
        }
    }

    @Test func aQuoteStatesTheMostTheMintCanCost() async throws {
        let quote = try await contract(node()).quoteMint(uri: "data:,", from: Vector.address)
        // 100,000 gas plus 20%, at twice the gas price plus the tip.
        #expect(quote.maxCost == 120_000 * 21)
        #expect(quote.transaction.nonce == 7)
        #expect(quote.transaction.chainID == 31337)
        #expect(quote.transaction.to.address == contractAddress)
    }

    @Test func anotherChainIsRefusedBeforeSigning() async {
        await #expect(throws: ContractError.wrongChain) {
            try await contract(node(chainID: 1)).quoteMint(uri: "data:,", from: Vector.address)
        }
    }

    @Test func anEmptyWalletIsToldItNeedsFunds() async {
        await #expect(throws: ContractError.self) {
            try await contract(node(balance: "0x0")).quoteMint(uri: "data:,", from: Vector.address)
        }
    }

    @Test func aRevertedMintIsNotReportedAsSuccess() async {
        await #expect(throws: ContractError.mintReverted) {
            try await contract { _, _ in ["status": "0x0"] }.waitForMint("0x1", attempts: 1)
        }
    }

    @Test func aMintThatNeverConfirmsStopsWaiting() async {
        await #expect(throws: ContractError.stillPending) {
            try await contract { _, _ in NSNull() }.waitForMint("0x1", attempts: 3, delay: 1_000)
        }
    }

    // MARK: Metadata and amounts

    @Test func metadataSurvivesTheTokenURI() throws {
        let metadata = NFTMetadata(name: "Café 🌊 \"quoted\"", description: "Two\nlines", image: "https://example.com/a.png")
        #expect(NFTMetadata(tokenURI: try metadata.tokenURI()) == metadata)
    }

    @Test(arguments: ["", "ipfs://x", "data:application/json;base64,", "data:application/json;base64,!!!", "data:application/json;base64,W10="])
    func malformedMetadataFallsBackToTheTokenNumber(uri: String) {
        #expect(NFT(id: 3, metadata: NFTMetadata(tokenURI: uri)).title == "NFT Sea #3")
    }

    @Test(arguments: ["http://example.com/a.png", "file:///etc/passwd", "javascript:alert(1)", ""])
    func onlySecureImagesAreLoaded(image: String) {
        #expect(NFT(id: 1, metadata: NFTMetadata(name: "x", image: image)).imageURL == nil)
    }

    @Test(arguments: [("0", "0 ETH"), ("1000000000000000000", "1 ETH"), ("1500000000000000000", "1.5 ETH"), ("999999999999999999", "0.99999 ETH"), ("12", "0 ETH")])
    func etherAmountsAreNeverRoundedUp(wei: String, text: String) throws {
        #expect(try #require(BigUInt(wei)).etherString() == text)
    }

    // MARK: Configuration

    @Test func theAppUsesATestNetworkUnlessADebugBuildIsTold() {
        #expect(ChainConfig.make(environment: [:]) == .sepolia)
        #expect(ChainConfig.sepolia.chainID == 11_155_111)
        let local = ChainConfig.make(environment: ["NFTSEA_RPC_URL": "http://127.0.0.1:8545", "NFTSEA_CHAIN_ID": "31337", "NFTSEA_CONTRACT": contractAddress])
        #expect(local.chainID == 31337)
        #expect(local.contractAddress == contractAddress)
    }
}
