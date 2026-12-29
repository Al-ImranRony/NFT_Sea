import BigInt
import Foundation
import Web3Core

enum ContractError: LocalizedError, Equatable {
    case notDeployed(network: String)
    case wrongChain
    case notEnoughFunds(needed: String)
    case mintReverted
    case stillPending
    case badResponse

    var errorDescription: String? {
        switch self {
        case .notDeployed(let network):
            return "The NFT Sea contract isn't on \(network) yet, so there is nothing to show or mint."
        case .wrongChain:
            return "The network isn't the test network this app expects. Nothing was signed."
        case .notEnoughFunds(let needed):
            return "Minting can cost up to \(needed). Add test ETH to your wallet from a faucet first."
        case .mintReverted:
            return "The network rejected the mint. No NFT was created."
        case .stillPending:
            return "The mint was sent but isn't confirmed yet. Check the NFTs tab in a few minutes."
        case .badResponse:
            return "The contract sent a reply the app couldn't read."
        }
    }
}

/// A mint that is ready to sign, with the most it can cost.
struct MintQuote {
    fileprivate(set) var transaction: CodableTransaction
    let maxCost: BigUInt
}

/// Reads from and mints on `contracts/NFTSea.sol`.
///
/// The contract is ERC-721 Enumerable, so a wallet's tokens can be listed with plain contract calls.
/// That is why the app needs no indexing service and no API key.
struct NFTSeaContract {
    let config: ChainConfig
    var rpc: EthereumRPC

    init(config: ChainConfig = .current, session: URLSession = .shared) {
        self.config = config
        rpc = EthereumRPC(url: config.rpcURL, session: session)
    }

    // MARK: Read

    /// The newest tokens of a wallet, newest first.
    func tokens(ownedBy owner: String, limit: Int = 30) async throws -> [NFT] {
        try await newest(limit, count: number("balanceOf", [owner])) { index in
            try await number("tokenOfOwnerByIndex", [owner, index])
        }
    }

    /// The newest tokens of the whole collection, newest first.
    func latestTokens(limit: Int = 30) async throws -> [NFT] {
        try await newest(limit, count: number("totalSupply", [])) { index in
            try await number("tokenByIndex", [index])
        }
    }

    private func newest(_ limit: Int, count: BigUInt, idAt: @escaping (BigUInt) async throws -> BigUInt) async throws -> [NFT] {
        let total = Int(clamping: count)
        let indexes = (max(0, total - limit)..<total).reversed()
        return try await withThrowingTaskGroup(of: (Int, NFT).self) { group in
            for index in indexes {
                group.addTask {
                    let id = try await idAt(BigUInt(index))
                    let uri = try await read("tokenURI", [id])["0"] as? String
                    return (index, NFT(id: UInt64(clamping: id), metadata: uri.flatMap(NFTMetadata.init(tokenURI:))))
                }
            }
            var tokens: [(Int, NFT)] = []
            for try await token in group { tokens.append(token) }
            return tokens.sorted { $0.0 > $1.0 }.map(\.1)
        }
    }

    // MARK: Mint

    /// Builds the mint and checks the chain and the balance. Nothing is signed or sent.
    func quoteMint(uri: String, from owner: String) async throws -> MintQuote {
        let (address, contract) = try deployed()
        guard try await rpc.quantity("eth_chainId") == BigUInt(config.chainID) else { throw ContractError.wrongChain }
        guard let data = contract.method("mint", parameters: [uri], extraData: nil) else { throw ContractError.badResponse }

        async let nonce = rpc.quantity("eth_getTransactionCount", [owner, "pending"])
        async let tip = rpc.quantity("eth_maxPriorityFeePerGas")
        async let gasPrice = rpc.quantity("eth_gasPrice")
        async let balance = rpc.balance(of: owner)
        async let estimate = rpc.quantity("eth_estimateGas", [["from": owner, "to": address.address, "data": data.toHexString().addHexPrefix()]])

        // Twice the current price leaves room for the base fee to rise. Unused gas and price are refunded.
        let maxFee = try await gasPrice * 2 + tip
        let gasLimit: BigUInt
        do {
            gasLimit = try await estimate * 12 / 10
        } catch RPCError.server(let message) where message.lowercased().contains("insufficient funds") {
            throw ContractError.notEnoughFunds(needed: (maxFee * 400_000).etherString())
        }
        let maxCost = gasLimit * maxFee
        guard try await balance >= maxCost else { throw ContractError.notEnoughFunds(needed: maxCost.etherString()) }

        let transaction = try await CodableTransaction(
            type: .eip1559, to: address, nonce: nonce, chainID: BigUInt(config.chainID), data: data,
            gasLimit: gasLimit, maxFeePerGas: maxFee, maxPriorityFeePerGas: tip
        )
        return MintQuote(transaction: transaction, maxCost: maxCost)
    }

    /// Signs and sends the mint. Returns the transaction hash.
    func send(_ quote: MintQuote, signedBy wallet: WalletService) async throws -> String {
        var transaction = quote.transaction
        try wallet.sign(&transaction)
        guard let raw = transaction.encode(for: .transaction),
              let hash = try await rpc.call("eth_sendRawTransaction", [raw.toHexString().addHexPrefix()], as: String.self) else {
            throw ContractError.badResponse
        }
        return hash
    }

    /// Waits until the mint is in a block. Throws if it reverted or takes longer than about two minutes.
    func waitForMint(_ hash: String, attempts: Int = 40, delay: UInt64 = 3_000_000_000) async throws {
        struct Receipt: Decodable { let status: String }
        for attempt in 0..<attempts {
            if attempt > 0 { try await Task.sleep(nanoseconds: delay) }
            // A dropped connection while waiting says nothing about the mint, so keep asking.
            let receipt = try? await rpc.call("eth_getTransactionReceipt", [hash], as: Receipt.self)
            try Task.checkCancellation()
            if let receipt = receipt {
                guard receipt.status == "0x1" else { throw ContractError.mintReverted }
                return
            }
        }
        throw ContractError.stillPending
    }

    // MARK: Contract calls

    private func number(_ method: String, _ parameters: [Any]) async throws -> BigUInt {
        guard let value = try await read(method, parameters)["0"] as? BigUInt else { throw ContractError.badResponse }
        return value
    }

    private func read(_ method: String, _ parameters: [Any]) async throws -> [String: Any] {
        let (address, contract) = try deployed()
        guard let data = contract.method(method, parameters: parameters, extraData: nil) else { throw ContractError.badResponse }
        let call: [String: Any] = ["to": address.address, "data": data.toHexString().addHexPrefix()]
        guard let hex = try await rpc.call("eth_call", [call, "latest"], as: String.self),
              let reply = Data.fromHex(hex), !reply.isEmpty,
              let decoded = try? contract.decodeReturnData(method, data: reply) else { throw ContractError.badResponse }
        return decoded
    }

    private func deployed() throws -> (EthereumAddress, EthereumContract) {
        guard let address = config.contractAddress.flatMap({ EthereumAddress($0) }) else {
            throw ContractError.notDeployed(network: config.name)
        }
        return (address, try EthereumContract(Self.abi))
    }

    /// The parts of the contract the app uses.
    private static let abi = """
    [
      {"type":"function","name":"mint","stateMutability":"nonpayable","inputs":[{"name":"uri","type":"string"}],"outputs":[{"name":"tokenId","type":"uint256"}]},
      {"type":"function","name":"balanceOf","stateMutability":"view","inputs":[{"name":"owner","type":"address"}],"outputs":[{"name":"","type":"uint256"}]},
      {"type":"function","name":"totalSupply","stateMutability":"view","inputs":[],"outputs":[{"name":"","type":"uint256"}]},
      {"type":"function","name":"tokenByIndex","stateMutability":"view","inputs":[{"name":"index","type":"uint256"}],"outputs":[{"name":"","type":"uint256"}]},
      {"type":"function","name":"tokenOfOwnerByIndex","stateMutability":"view","inputs":[{"name":"owner","type":"address"},{"name":"index","type":"uint256"}],"outputs":[{"name":"","type":"uint256"}]},
      {"type":"function","name":"tokenURI","stateMutability":"view","inputs":[{"name":"tokenId","type":"uint256"}],"outputs":[{"name":"","type":"string"}]}
    ]
    """
}
