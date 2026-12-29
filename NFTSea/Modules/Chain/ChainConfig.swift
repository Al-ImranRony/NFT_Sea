import Foundation

/// The network the app talks to. Test networks only: `NFTSeaContract` refuses to sign for any other chain.
struct ChainConfig: Equatable {
    let name: String
    let chainID: UInt64
    let rpcURL: URL
    /// The deployed `contracts/NFTSea.sol`, or nil while there is none on this network.
    let contractAddress: String?

    static let sepolia = ChainConfig(
        name: "Sepolia",
        chainID: 11_155_111,
        rpcURL: URL(string: "https://ethereum-sepolia-rpc.publicnode.com")!,
        // Set this to the address printed by `bun run deploy` in contracts/.
        contractAddress: nil
    )

    static let current = make(environment: ProcessInfo.processInfo.environment)

    /// Debug builds can point at a local chain, which is how the end-to-end test mints for real.
    static func make(environment: [String: String]) -> ChainConfig {
        #if DEBUG
        if let url = environment["NFTSEA_RPC_URL"].flatMap(URL.init(string:)),
           let chainID = environment["NFTSEA_CHAIN_ID"].flatMap(UInt64.init) {
            return ChainConfig(name: "Local chain", chainID: chainID, rpcURL: url,
                               contractAddress: environment["NFTSEA_CONTRACT"])
        }
        #endif
        return .sepolia
    }
}
