// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {Initializable} from "@openzeppelin/contracts/proxy/utils/Initializable.sol";
import {UUPSUpgradeable} from "@openzeppelin/contracts/proxy/utils/UUPSUpgradeable.sol";
import {A19StableCoin} from "./A19StableCoin.sol";
import {A19AggregatorV3Interface} from "./A19Mocks.sol";

/// @title A19EngineV1
/// @notice UUPS-upgradeable collateral-backed stablecoin engine, V1:
/// minting is FEE-FREE. Deployed behind an ERC1967Proxy; all state
/// (collateral, debt, treasury, owner) lives in the proxy.
/// A19EngineV2 inherits this contract and only overrides the fee hook and
/// version, so the storage layout is identical by construction.
contract A19EngineV1 is Initializable, UUPSUpgradeable {
    error A19Engine__AmountMustBeMoreThanZero();
    error A19Engine__TransferFailed();
    error A19Engine__BreaksHealthFactor(uint256 healthFactor);
    error A19Engine__MintFailed();
    error A19Engine__NotOwner();
    error A19Engine__ZeroAddress();
    error A19Engine__InsufficientCollateral();
    error A19Engine__InsufficientDebt();
    error A19Engine__MintAmountNotAboveFee();

    uint256 internal constant ADDITIONAL_FEED_PRECISION = 1e10;
    uint256 internal constant PRECISION = 1e18;
    uint256 internal constant LIQUIDATION_THRESHOLD = 50; // 50%
    uint256 internal constant LIQUIDATION_PRECISION = 100;
    uint256 internal constant MIN_HEALTH_FACTOR = 1e18;

    // ---- storage (proxy) — V2 must not reorder/add before these ----
    IERC20 internal s_collateralToken;
    A19AggregatorV3Interface internal s_priceFeed;
    A19StableCoin internal s_stableCoin;
    address internal s_treasury;
    address internal s_owner;
    mapping(address user => uint256 amount) internal s_collateralDeposited;
    mapping(address user => uint256 amount) internal s_debt;

    event CollateralDeposited(address indexed user, uint256 amount);
    event CollateralRedeemed(address indexed user, uint256 amount);
    event Minted(address indexed user, uint256 amountMinted, uint256 feeToTreasury);
    event Burned(address indexed user, uint256 amount);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    modifier moreThanZero(uint256 amount) {
        if (amount == 0) revert A19Engine__AmountMustBeMoreThanZero();
        _;
    }

    modifier onlyOwner() {
        if (msg.sender != s_owner) revert A19Engine__NotOwner();
        _;
    }

    /// @custom:oz-upgrades-unsafe-allow constructor
    constructor() {
        _disableInitializers();
    }

    function initialize(address collateralToken, address priceFeed, address stableCoin, address treasury, address owner_)
        external
        initializer
    {
        if (
            collateralToken == address(0) || priceFeed == address(0) || stableCoin == address(0)
                || treasury == address(0) || owner_ == address(0)
        ) revert A19Engine__ZeroAddress();
        s_collateralToken = IERC20(collateralToken);
        s_priceFeed = A19AggregatorV3Interface(priceFeed);
        s_stableCoin = A19StableCoin(stableCoin);
        s_treasury = treasury;
        s_owner = owner_;
    }

    // ---------------- fee hook (the V1 -> V2 change) ----------------

    /// @notice Flat minting fee in stablecoin units. V1: free. V2 overrides to 1e18 ($1).
    function mintFee() public pure virtual returns (uint256) {
        return 0;
    }

    function version() public pure virtual returns (uint256) {
        return 1;
    }

    // ---------------- core ----------------

    function depositCollateralAndMint(uint256 amountCollateral, uint256 amountToMint) external {
        depositCollateral(amountCollateral);
        mint(amountToMint);
    }

    function depositCollateral(uint256 amountCollateral) public moreThanZero(amountCollateral) {
        s_collateralDeposited[msg.sender] += amountCollateral;
        emit CollateralDeposited(msg.sender, amountCollateral);
        if (!s_collateralToken.transferFrom(msg.sender, address(this), amountCollateral)) {
            revert A19Engine__TransferFailed();
        }
    }

    /// @notice Mint `amount` stablecoins of debt. Fee mechanism (V2): the flat
    /// $1 fee (1e18 units) is DEDUCTED from the proceeds — the borrower
    /// receives `amount - fee`, the treasury receives `fee`, total minted
    /// equals the debt increase `amount`. In V1 fee = 0, borrower gets all.
    function mint(uint256 amount) public moreThanZero(amount) {
        uint256 fee = mintFee();
        if (amount <= fee) revert A19Engine__MintAmountNotAboveFee();
        s_debt[msg.sender] += amount;
        _revertIfHealthFactorIsBroken(msg.sender);
        if (!s_stableCoin.mint(msg.sender, amount - fee)) revert A19Engine__MintFailed();
        if (fee > 0) {
            if (!s_stableCoin.mint(s_treasury, fee)) revert A19Engine__MintFailed();
        }
        emit Minted(msg.sender, amount, fee);
    }

    function burn(uint256 amount) public moreThanZero(amount) {
        if (s_debt[msg.sender] < amount) revert A19Engine__InsufficientDebt();
        s_debt[msg.sender] -= amount;
        if (!s_stableCoin.transferFrom(msg.sender, address(this), amount)) revert A19Engine__TransferFailed();
        s_stableCoin.burn(amount);
        emit Burned(msg.sender, amount);
    }

    function redeemCollateral(uint256 amountCollateral) public moreThanZero(amountCollateral) {
        if (s_collateralDeposited[msg.sender] < amountCollateral) revert A19Engine__InsufficientCollateral();
        s_collateralDeposited[msg.sender] -= amountCollateral;
        emit CollateralRedeemed(msg.sender, amountCollateral);
        if (!s_collateralToken.transfer(msg.sender, amountCollateral)) revert A19Engine__TransferFailed();
        _revertIfHealthFactorIsBroken(msg.sender);
    }

    // ---------------- health factor / pricing ----------------

    function getHealthFactor(address user) public view returns (uint256) {
        uint256 debt = s_debt[user];
        if (debt == 0) return type(uint256).max;
        uint256 collateralAdjusted =
            (getUsdValue(s_collateralDeposited[user]) * LIQUIDATION_THRESHOLD) / LIQUIDATION_PRECISION;
        return (collateralAdjusted * PRECISION) / debt;
    }

    function _revertIfHealthFactorIsBroken(address user) internal view {
        uint256 hf = getHealthFactor(user);
        if (hf < MIN_HEALTH_FACTOR) revert A19Engine__BreaksHealthFactor(hf);
    }

    function getUsdValue(uint256 amount) public view returns (uint256) {
        (, int256 price,,,) = s_priceFeed.latestRoundData();
        return ((uint256(price) * ADDITIONAL_FEED_PRECISION) * amount) / PRECISION;
    }

    function getTokenAmountFromUsd(uint256 usdAmount) public view returns (uint256) {
        (, int256 price,,,) = s_priceFeed.latestRoundData();
        return (usdAmount * PRECISION) / (uint256(price) * ADDITIONAL_FEED_PRECISION);
    }

    // ---------------- views / admin ----------------

    function getCollateralOf(address user) external view returns (uint256) {
        return s_collateralDeposited[user];
    }

    function getDebtOf(address user) external view returns (uint256) {
        return s_debt[user];
    }

    function getTreasury() external view returns (address) {
        return s_treasury;
    }

    function owner() external view returns (address) {
        return s_owner;
    }

    function getStableCoin() external view returns (address) {
        return address(s_stableCoin);
    }

    function transferOwnership(address newOwner) external onlyOwner {
        if (newOwner == address(0)) revert A19Engine__ZeroAddress();
        emit OwnershipTransferred(s_owner, newOwner);
        s_owner = newOwner;
    }

    function _authorizeUpgrade(address) internal override onlyOwner {}
}
