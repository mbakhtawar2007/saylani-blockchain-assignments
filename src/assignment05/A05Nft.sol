// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {ERC721} from "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

/// @title Assignment 5 — ERC-721 NFT
/// @notice A non-fungible token collection built on OpenZeppelin's ERC721.
///         Each mint creates a token with a new, distinct token ID (1, 2, 3,
///         ...). Ownership of any token can be checked with `ownerOf`, and
///         the owner can transfer a token to another wallet.
contract A05Nft is ERC721, Ownable {
    /// @dev Next token ID to mint. Starts at 1 so ID 0 never exists.
    uint256 private s_nextTokenId = 1;

    event NftMinted(address indexed to, uint256 indexed tokenId);

    /// @param name_ Collection name.
    /// @param symbol_ Collection symbol.
    /// @param initialOwner The only address allowed to mint.
    constructor(string memory name_, string memory symbol_, address initialOwner)
        ERC721(name_, symbol_)
        Ownable(initialOwner)
    {}

    /// @notice Mint a new NFT to `to` and return its distinct token ID.
    function mint(address to) external onlyOwner returns (uint256 tokenId) {
        tokenId = s_nextTokenId++;
        _safeMint(to, tokenId);
        emit NftMinted(to, tokenId);
    }

    /// @notice The token ID that the next mint will create.
    function nextTokenId() external view returns (uint256) {
        return s_nextTokenId;
    }
}
