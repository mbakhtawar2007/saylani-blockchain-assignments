// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {A18DecentralizedStableCoin} from "./A18DecentralizedStableCoin.sol";
import {A18AggregatorV3Interface} from "./A18AggregatorV3Interface.sol";

/// @title A18DSCEngine
/// @notice Patrick Collins style collateral-backed stablecoin engine (single
/// collateral type for simplicity: mock WETH priced by a Chainlink-style feed).
/// Users deposit WETH, mint DSC up to 50% of collateral USD value
/// (liquidation threshold), and positions with health factor < 1 can be
/// liquidated for a 10% bonus.
contract A18DSCEngine {
    error A18Engine__AmountMustBeMoreThanZero();
    error A18Engine__TransferFailed();
    error A18Engine__BreaksHealthFactor(uint256 healthFactor);
    error A18Engine__MintFailed();
    error A18Engine__HealthFactorOk();
    error A18Engine__HealthFactorNotImproved();
    error A18Engine__InsufficientCollateral();
    error A18Engine__InsufficientDebt();

    uint256 private constant ADDITIONAL_FEED_PRECISION = 1e10; // feed 8 decimals -> 18
    uint256 private constant PRECISION = 1e18;
    uint256 private constant LIQUIDATION_THRESHOLD = 50; // 50%
    uint256 private constant LIQUIDATION_PRECISION = 100;
    uint256 private constant MIN_HEALTH_FACTOR = 1e18;
    uint256 private constant LIQUIDATION_BONUS = 10; // 10%

    IERC20 private immutable i_collateralToken;
    A18AggregatorV3Interface private immutable i_priceFeed;
    A18DecentralizedStableCoin private immutable i_dsc;

    mapping(address user => uint256 amount) private s_collateralDeposited;
    mapping(address user => uint256 amount) private s_dscMinted;

    event CollateralDeposited(address indexed user, uint256 amount);
    event CollateralRedeemed(address indexed redeemedFrom, address indexed redeemedTo, uint256 amount);
    event DscMinted(address indexed user, uint256 amount);
    event DscBurned(address indexed onBehalfOf, address indexed dscFrom, uint256 amount);
    event Liquidated(address indexed user, address indexed liquidator, uint256 debtCovered, uint256 collateralSeized);

    modifier moreThanZero(uint256 amount) {
        if (amount == 0) revert A18Engine__AmountMustBeMoreThanZero();
        _;
    }

    constructor(address collateralToken, address priceFeed, address dsc) {
        i_collateralToken = IERC20(collateralToken);
        i_priceFeed = A18AggregatorV3Interface(priceFeed);
        i_dsc = A18DecentralizedStableCoin(dsc);
    }

    // ---------------- external ----------------

    function depositCollateralAndMintDsc(uint256 amountCollateral, uint256 amountDscToMint) external {
        depositCollateral(amountCollateral);
        mintDsc(amountDscToMint);
    }

    function depositCollateral(uint256 amountCollateral) public moreThanZero(amountCollateral) {
        s_collateralDeposited[msg.sender] += amountCollateral;
        emit CollateralDeposited(msg.sender, amountCollateral);
        bool success = i_collateralToken.transferFrom(msg.sender, address(this), amountCollateral);
        if (!success) revert A18Engine__TransferFailed();
    }

    function mintDsc(uint256 amountDscToMint) public moreThanZero(amountDscToMint) {
        s_dscMinted[msg.sender] += amountDscToMint;
        _revertIfHealthFactorIsBroken(msg.sender);
        bool minted = i_dsc.mint(msg.sender, amountDscToMint);
        if (!minted) revert A18Engine__MintFailed();
        emit DscMinted(msg.sender, amountDscToMint);
    }

    function redeemCollateralForDsc(uint256 amountCollateral, uint256 amountDscToBurn) external {
        burnDsc(amountDscToBurn);
        redeemCollateral(amountCollateral);
    }

    function redeemCollateral(uint256 amountCollateral) public moreThanZero(amountCollateral) {
        if (s_collateralDeposited[msg.sender] < amountCollateral) revert A18Engine__InsufficientCollateral();
        s_collateralDeposited[msg.sender] -= amountCollateral;
        emit CollateralRedeemed(msg.sender, msg.sender, amountCollateral);
        bool success = i_collateralToken.transfer(msg.sender, amountCollateral);
        if (!success) revert A18Engine__TransferFailed();
        _revertIfHealthFactorIsBroken(msg.sender);
    }

    function burnDsc(uint256 amount) public moreThanZero(amount) {
        _burnDsc(amount, msg.sender, msg.sender);
    }

    /// @notice Liquidate an unhealthy position: liquidator pays `debtToCover`
    /// DSC (burned, reducing the user's debt) and receives collateral worth
    /// that amount plus a 10% bonus.
    function liquidate(address user, uint256 debtToCover) external moreThanZero(debtToCover) {
        uint256 startingHealthFactor = _healthFactor(user);
        if (startingHealthFactor >= MIN_HEALTH_FACTOR) revert A18Engine__HealthFactorOk();
        if (s_dscMinted[user] < debtToCover) revert A18Engine__InsufficientDebt();

        uint256 tokenAmountFromDebtCovered = getTokenAmountFromUsd(debtToCover);
        uint256 bonusCollateral = (tokenAmountFromDebtCovered * LIQUIDATION_BONUS) / LIQUIDATION_PRECISION;
        uint256 totalCollateralToRedeem = tokenAmountFromDebtCovered + bonusCollateral;
        if (s_collateralDeposited[user] < totalCollateralToRedeem) revert A18Engine__InsufficientCollateral();

        s_collateralDeposited[user] -= totalCollateralToRedeem;
        emit CollateralRedeemed(user, msg.sender, totalCollateralToRedeem);
        _burnDsc(debtToCover, user, msg.sender);
        bool success = i_collateralToken.transfer(msg.sender, totalCollateralToRedeem);
        if (!success) revert A18Engine__TransferFailed();

        uint256 endingHealthFactor = _healthFactor(user);
        if (endingHealthFactor <= startingHealthFactor && s_dscMinted[user] != 0) {
            revert A18Engine__HealthFactorNotImproved();
        }
        emit Liquidated(user, msg.sender, debtToCover, totalCollateralToRedeem);
    }

    // ---------------- internal ----------------

    function _burnDsc(uint256 amountDscToBurn, address onBehalfOf, address dscFrom) private {
        if (s_dscMinted[onBehalfOf] < amountDscToBurn) revert A18Engine__InsufficientDebt();
        s_dscMinted[onBehalfOf] -= amountDscToBurn;
        bool success = i_dsc.transferFrom(dscFrom, address(this), amountDscToBurn);
        if (!success) revert A18Engine__TransferFailed();
        i_dsc.burn(amountDscToBurn);
        emit DscBurned(onBehalfOf, dscFrom, amountDscToBurn);
    }

    function _healthFactor(address user) private view returns (uint256) {
        uint256 totalDscMinted = s_dscMinted[user];
        if (totalDscMinted == 0) return type(uint256).max;
        uint256 collateralValueInUsd = getUsdValue(s_collateralDeposited[user]);
        uint256 collateralAdjustedForThreshold =
            (collateralValueInUsd * LIQUIDATION_THRESHOLD) / LIQUIDATION_PRECISION;
        return (collateralAdjustedForThreshold * PRECISION) / totalDscMinted;
    }

    function _revertIfHealthFactorIsBroken(address user) private view {
        uint256 userHealthFactor = _healthFactor(user);
        if (userHealthFactor < MIN_HEALTH_FACTOR) {
            revert A18Engine__BreaksHealthFactor(userHealthFactor);
        }
    }

    // ---------------- views ----------------

    function getHealthFactor(address user) external view returns (uint256) {
        return _healthFactor(user);
    }

    /// @notice USD value (18 decimals) of `amount` collateral tokens.
    function getUsdValue(uint256 amount) public view returns (uint256) {
        (, int256 price,,,) = i_priceFeed.latestRoundData();
        // price is 8 decimals; scale to 18, then value = price * amount / 1e18
        return ((uint256(price) * ADDITIONAL_FEED_PRECISION) * amount) / PRECISION;
    }

    /// @notice Collateral token amount worth `usdAmountInWei` USD (18 decimals).
    function getTokenAmountFromUsd(uint256 usdAmountInWei) public view returns (uint256) {
        (, int256 price,,,) = i_priceFeed.latestRoundData();
        return (usdAmountInWei * PRECISION) / (uint256(price) * ADDITIONAL_FEED_PRECISION);
    }

    function getAccountInformation(address user)
        external
        view
        returns (uint256 totalDscMinted, uint256 collateralValueInUsd)
    {
        return (s_dscMinted[user], getUsdValue(s_collateralDeposited[user]));
    }

    function getCollateralBalanceOfUser(address user) external view returns (uint256) {
        return s_collateralDeposited[user];
    }

    function getCollateralToken() external view returns (address) {
        return address(i_collateralToken);
    }

    function getPriceFeed() external view returns (address) {
        return address(i_priceFeed);
    }

    function getDsc() external view returns (address) {
        return address(i_dsc);
    }

    function getLiquidationThreshold() external pure returns (uint256) {
        return LIQUIDATION_THRESHOLD;
    }

    function getLiquidationBonus() external pure returns (uint256) {
        return LIQUIDATION_BONUS;
    }

    function getMinHealthFactor() external pure returns (uint256) {
        return MIN_HEALTH_FACTOR;
    }
}
