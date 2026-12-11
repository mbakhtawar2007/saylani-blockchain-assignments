// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {ERC721} from "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

/// @title Assignment 7 — factory-created ERC-20 token
/// @notice Initial supply is minted to the project creator.
contract A07Token is ERC20 {
    constructor(string memory name_, string memory symbol_, uint256 initialSupply, address creator)
        ERC20(name_, symbol_)
    {
        _mint(creator, initialSupply * 10 ** decimals());
    }
}

/// @title Assignment 7 — factory-created NFT collection
/// @notice Only the project's marketplace (set as `minter` by the factory in
///         the same transaction that creates everything) can mint.
contract A07NftCollection is ERC721, Ownable {
    error A07NftCollection__NotMinter();

    uint256 private s_nextTokenId = 1;

    /// @notice The only address allowed to mint (the project marketplace).
    address public minter;

    constructor(string memory name_, string memory symbol_, address initialOwner)
        ERC721(name_, symbol_)
        Ownable(initialOwner)
    {}

    /// @notice Set the minter. Called by the factory right after deployment.
    function setMinter(address newMinter) external onlyOwner {
        minter = newMinter;
    }

    function mint(address to) external returns (uint256 tokenId) {
        if (msg.sender != minter) revert A07NftCollection__NotMinter();
        tokenId = s_nextTokenId++;
        _safeMint(to, tokenId);
    }
}

/// @title Assignment 7 — factory-created marketplace
/// @notice Same minting-marketplace behaviour as Assignment 6: approve 5
///         ERC-20 tokens, call `buy()`, receive one newly minted NFT.
contract A07Marketplace {
    using SafeERC20 for IERC20;

    uint256 public constant PRICE = 5 ether;

    IERC20 public immutable paymentToken;
    A07NftCollection public immutable nft;

    event NftPurchased(address indexed buyer, uint256 indexed tokenId, uint256 price);

    constructor(address paymentToken_, address nft_) {
        paymentToken = IERC20(paymentToken_);
        nft = A07NftCollection(nft_);
    }

    function buy() external returns (uint256 tokenId) {
        paymentToken.safeTransferFrom(msg.sender, address(this), PRICE);
        tokenId = nft.mint(msg.sender);
        emit NftPurchased(msg.sender, tokenId, PRICE);
    }
}

/// @title Assignment 7 — factory contract
/// @notice One call to `createProject` deploys, in a single transaction:
///         1. a new ERC-20 token (supply minted to the creator),
///         2. a new ERC-721 NFT collection, and
///         3. a marketplace wired to both (and authorised as NFT minter).
///         The three addresses are recorded against the creator, so every
///         creator can look up their own projects afterwards.
contract A07ProjectFactory {
    error A07ProjectFactory__EmptyName();

    struct Project {
        address creator;
        address token;
        address nftCollection;
        address marketplace;
        uint256 createdAt;
    }

    /// @notice Every project ever created, in creation order.
    Project[] public allProjects;

    /// @dev Projects grouped by creator, so each creator finds their own.
    mapping(address => Project[]) private s_projectsByCreator;

    event ProjectCreated(
        address indexed creator, address token, address nftCollection, address marketplace, uint256 projectIndex
    );

    /// @notice Deploy a token + NFT collection + marketplace in one transaction
    ///         and record their addresses under `msg.sender`.
    /// @param tokenName ERC-20 name. @param tokenSymbol ERC-20 symbol.
    /// @param tokenSupply Whole tokens minted to the creator.
    /// @param nftName ERC-721 collection name. @param nftSymbol ERC-721 symbol.
    /// @return project The recorded project (creator + three addresses).
    function createProject(
        string memory tokenName,
        string memory tokenSymbol,
        uint256 tokenSupply,
        string memory nftName,
        string memory nftSymbol
    ) external returns (Project memory project) {
        if (bytes(tokenName).length == 0 || bytes(nftName).length == 0) {
            revert A07ProjectFactory__EmptyName();
        }

        A07Token token = new A07Token(tokenName, tokenSymbol, tokenSupply, msg.sender);
        // The factory briefly owns the collection so it can authorise the
        // marketplace as minter, then hands ownership to the creator.
        A07NftCollection nftCollection = new A07NftCollection(nftName, nftSymbol, address(this));
        A07Marketplace marketplace = new A07Marketplace(address(token), address(nftCollection));
        nftCollection.setMinter(address(marketplace));
        nftCollection.transferOwnership(msg.sender);

        project = Project({
            creator: msg.sender,
            token: address(token),
            nftCollection: address(nftCollection),
            marketplace: address(marketplace),
            createdAt: block.timestamp
        });
        allProjects.push(project);
        s_projectsByCreator[msg.sender].push(project);

        emit ProjectCreated(
            msg.sender, address(token), address(nftCollection), address(marketplace), allProjects.length - 1
        );
    }

    /// @notice All projects created by `creator` (empty if they made none).
    function getProjectsByCreator(address creator) external view returns (Project[] memory) {
        return s_projectsByCreator[creator];
    }

    /// @notice How many projects `creator` has created.
    function projectCountOf(address creator) external view returns (uint256) {
        return s_projectsByCreator[creator].length;
    }

    /// @notice Total projects created through this factory.
    function totalProjects() external view returns (uint256) {
        return allProjects.length;
    }
}
