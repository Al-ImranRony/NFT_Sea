import BigInt
import Foundation

enum RPCError: LocalizedError, Equatable {
    case offline
    case badResponse
    case server(String)

    var errorDescription: String? {
        switch self {
        case .offline: return "Can't reach the network. Check your connection and try again."
        case .badResponse: return "The network sent a reply the app couldn't read. Please try again."
        case .server(let message): return "The network refused the request: \(message)"
        }
    }
}

/// A minimal Ethereum JSON-RPC client.
struct EthereumRPC {
    let url: URL
    var session: URLSession = .shared

    private struct Reply<Result: Decodable>: Decodable {
        struct Failure: Decodable { let message: String }
        let result: Result?
        let error: Failure?
    }

    /// Returns nil when the node answers with a null result, as it does for a pending receipt.
    func call<Result: Decodable>(_ method: String, _ params: [Any], as type: Result.Type) async throws -> Result? {
        var request = URLRequest(url: url, timeoutInterval: 20)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: [
            "jsonrpc": "2.0", "id": 1, "method": method, "params": params,
        ])

        let data: Data
        do {
            data = try await session.data(for: request).0
        } catch let error as URLError where error.code == .cancelled {
            throw CancellationError()
        } catch {
            throw RPCError.offline
        }
        guard let reply = try? JSONDecoder().decode(Reply<Result>.self, from: data) else { throw RPCError.badResponse }
        if let error = reply.error { throw RPCError.server(error.message) }
        return reply.result
    }

    func quantity(_ method: String, _ params: [Any] = []) async throws -> BigUInt {
        guard let hex = try await call(method, params, as: String.self), hex.hasPrefix("0x"),
              let value = BigUInt(hex.dropFirst(2), radix: 16) else { throw RPCError.badResponse }
        return value
    }

    func balance(of address: String) async throws -> BigUInt {
        try await quantity("eth_getBalance", [address, "latest"])
    }
}

extension BigUInt {
    var rpcHex: String { "0x" + String(self, radix: 16) }

    /// Wei as ETH, cut (not rounded up) to `decimals` places so a balance is never overstated.
    func etherString(decimals: Int = 5) -> String {
        let (whole, wei) = quotientAndRemainder(dividingBy: BigUInt(10).power(18))
        let padded = String(repeating: "0", count: 18 - String(wei).count) + String(wei)
        var fraction = String(padded.prefix(decimals))
        while fraction.hasSuffix("0") { fraction.removeLast() }
        return fraction.isEmpty ? "\(whole) ETH" : "\(whole).\(fraction) ETH"
    }
}
