import Foundation

/// The ERC-721 metadata of one token.
struct NFTMetadata: Codable, Equatable {
    var name: String
    var description: String?
    var image: String?

    private static let prefix = "data:application/json;base64,"

    /// Puts the metadata inside the token URI itself, so it lives on chain and needs no server.
    func tokenURI() throws -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        return try Self.prefix + encoder.encode(self).base64EncodedString()
    }

    init(name: String, description: String? = nil, image: String? = nil) {
        self.name = name
        self.description = description
        self.image = image
    }

    /// Anyone can mint, so the URI may hold anything. Returns nil when it isn't on-chain JSON metadata.
    init?(tokenURI: String) {
        guard tokenURI.hasPrefix(Self.prefix),
              let data = Data(base64Encoded: String(tokenURI.dropFirst(Self.prefix.count))),
              let metadata = try? JSONDecoder().decode(NFTMetadata.self, from: data) else { return nil }
        self = metadata
    }
}

struct NFT: Equatable {
    let id: UInt64
    let metadata: NFTMetadata?

    var title: String {
        let name = metadata?.name.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return name.isEmpty ? "NFT Sea #\(id)" : "\(name) #\(id)"
    }

    /// Only https images are loaded.
    var imageURL: URL? {
        metadata?.image.flatMap(URL.init(string:)).flatMap { $0.scheme?.lowercased() == "https" ? $0 : nil }
    }
}
