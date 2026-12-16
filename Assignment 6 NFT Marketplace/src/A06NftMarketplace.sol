// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {ERC721} from "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

/// @title Assignment 6 — payment token
/// @notice The ERC-20 token buyers pay with. Initial supply goes to deployer.
contract A06PaymentToken is ERC20 {
    constructor(string memory name_, string memory symbol_, uint256 initialSupply) ERC20(name_, symbol_) {
        _mint(msg.sender, initialSupply * 10 ** decimals());
    }
}

/// @title Assignment 6 — marketplace NFT collection
/// @notice Only the marketplace (its owner) can mint, so an NFT from this
///         collection can only be obtained by paying the marketplace.
contract A06MarketplaceNft is ERC721, Ownable {
    uint256 private s_nextTokenId = 1;

    constructor(string memory name_, string memory symbol_, address initialOwner)
        ERC721(name_, symbol_)
        Ownable(initialOwner)
    {}

    /// @notice Mint a new NFT to `to`; returns its distinct token ID.
    function mint(address to) external onlyOwner returns (uint256 tokenId) {
        tokenId = s_nextTokenId++;
        _safeMint(to, tokenId);
    }

    function nextTokenId() external view returns (uint256) {
        return s_nextTokenId;
    }
}

/// @title Assignment 6 — NFT marketplace (minting marketplace)
/// @notice A user first `approve`s the marketplace to spend 5 ERC-20 tokens,
///         then calls `buy()`. The marketplace pulls exactly 5 tokens with
///         `transferFrom` and mints one newly created NFT to the buyer.
///         Without a prior approval (or with too small a balance) the
///         purchase reverts and no NFT is minted.
contract A06NftMarketplace {
    using SafeERC20 for IERC20;

    /// @notice Price of one NFT: five whole ERC-20 tokens (18 decimals).
    uint256 public constant PRICE = 5 ether;

    /// @notice The ERC-20 token accepted as payment.
    IERC20 public immutable paymentToken;

    /// @notice The NFT collection this marketplace mints from. Deployed by
    ///         the marketplace itself, so the marketplace is its owner and
    ///         the only possible minter.
    A06MarketplaceNft public immutable nft;

    event NftPurchased(address indexed buyer, uint256 indexed tokenId, uint256 price);

    /// @param paymentToken_ Address of the ERC-20 payment token.
    /// @param nftName Name of the NFT collection to create.
    /// @param nftSymbol Symbol of the NFT collection to create.
    constructor(address paymentToken_, string memory nftName, string memory nftSymbol) {
        paymentToken = IERC20(paymentToken_);
        nft = new A06MarketplaceNft(nftName, nftSymbol, address(this));
    }

    /// @notice Buy one newly minted NFT for exactly `PRICE` (5 tokens).
    /// @dev The buyer must have approved this contract for at least `PRICE`
    ///      beforehand; `transferFrom` reverts otherwise. Payment is taken
    ///      before minting, so a failed payment can never produce an NFT.
    /// @return tokenId The ID of the NFT minted to the buyer.
    function buy() external returns (uint256 tokenId) {
        paymentToken.safeTransferFrom(msg.sender, address(this), PRICE);
        tokenId = nft.mint(msg.sender);
        emit NftPurchased(msg.sender, tokenId, PRICE);
    }
}
