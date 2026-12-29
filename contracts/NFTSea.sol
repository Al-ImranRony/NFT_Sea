// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ERC721} from "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import {ERC721Enumerable} from "@openzeppelin/contracts/token/ERC721/extensions/ERC721Enumerable.sol";
import {ERC721URIStorage} from "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";

/// @title NFT Sea collection (test networks only)
/// @notice Anyone can mint a token to themselves. Enumerable, so the app can list
///         a wallet's tokens through plain JSON-RPC, with no indexer or API key.
contract NFTSea is ERC721Enumerable, ERC721URIStorage {
    uint256 private _nextTokenId = 1;

    error EmptyTokenURI();

    constructor() ERC721("NFT Sea", "NSEA") {}

    /// @notice Mints the next token to the caller.
    function mint(string calldata uri) external returns (uint256 tokenId) {
        if (bytes(uri).length == 0) revert EmptyTokenURI();
        tokenId = _nextTokenId++;
        _setTokenURI(tokenId, uri);
        _safeMint(msg.sender, tokenId);
    }

    function tokenURI(uint256 tokenId) public view override(ERC721, ERC721URIStorage) returns (string memory) {
        return super.tokenURI(tokenId);
    }

    function supportsInterface(bytes4 id) public view override(ERC721Enumerable, ERC721URIStorage) returns (bool) {
        return super.supportsInterface(id);
    }

    function _update(address to, uint256 tokenId, address auth)
        internal
        override(ERC721, ERC721Enumerable)
        returns (address)
    {
        return super._update(to, tokenId, auth);
    }

    function _increaseBalance(address account, uint128 value) internal override(ERC721, ERC721Enumerable) {
        super._increaseBalance(account, value);
    }
}
