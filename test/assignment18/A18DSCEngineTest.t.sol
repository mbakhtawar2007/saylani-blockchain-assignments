// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {Test} from "forge-std/Test.sol";
import {A18DecentralizedStableCoin} from "../../src/assignment18/A18DecentralizedStableCoin.sol";
import {A18DSCEngine} from "../../src/assignment18/A18DSCEngine.sol";
import {A18MockWETH, A18MockV3Aggregator} from "../../src/assignment18/A18Mocks.sol";

contract A18DSCEngineTest is Test {
    A18DecentralizedStableCoin dsc;
    A18DSCEngine engine;
    A18MockWETH weth;
    A18MockV3Aggregator feed;

    address user = makeAddr("user");
    address liquidator = makeAddr("liquidator");

    int256 constant ETH_PRICE = 2000e8; // $2,000, 8 decimals
    uint256 constant COLLATERAL = 10 ether; // $20,000

    function setUp() public {
        weth = new A18MockWETH();
        feed = new A18MockV3Aggregator(8, ETH_PRICE);
        dsc = new A18DecentralizedStableCoin();
        engine = new A18DSCEngine(address(weth), address(feed), address(dsc));
        dsc.transferOwnership(address(engine));

        weth.mint(user, 100 ether);
        weth.mint(liquidator, 100 ether);
    }

    function _deposit(address who, uint256 amount) internal {
        vm.startPrank(who);
        weth.approve(address(engine), amount);
        engine.depositCollateral(amount);
        vm.stopPrank();
    }

    function testPriceFeedValuation() public view {
        assertEq(engine.getUsdValue(1 ether), 2000e18);
        assertEq(engine.getUsdValue(COLLATERAL), 20_000e18);
        assertEq(engine.getTokenAmountFromUsd(2000e18), 1 ether);
    }

    function testDepositAndMintHappyPath() public {
        vm.startPrank(user);
        weth.approve(address(engine), COLLATERAL);
        engine.depositCollateralAndMintDsc(COLLATERAL, 1000e18);
        vm.stopPrank();

        assertEq(dsc.balanceOf(user), 1000e18);
        assertEq(engine.getCollateralBalanceOfUser(user), COLLATERAL);
        (uint256 debt, uint256 collateralValue) = engine.getAccountInformation(user);
        assertEq(debt, 1000e18);
        assertEq(collateralValue, 20_000e18);
        // HF = (20,000 * 50%) / 1,000 = 10
        assertEq(engine.getHealthFactor(user), 10e18);
    }

    function testMintingBeyondCollateralReverts() public {
        _deposit(user, COLLATERAL); // max mint = 50% of $20,000 = 10,000 DSC
        vm.prank(user);
        vm.expectRevert(
            abi.encodeWithSelector(
                A18DSCEngine.A18Engine__BreaksHealthFactor.selector, uint256(999900009999000099)
            )
        );
        engine.mintDsc(10_001e18);
    }

    function testMintExactlyAtLimitSucceeds() public {
        _deposit(user, COLLATERAL);
        vm.prank(user);
        engine.mintDsc(10_000e18);
        assertEq(engine.getHealthFactor(user), 1e18);
    }

    function testPriceDropLowersHealthFactor() public {
        vm.startPrank(user);
        weth.approve(address(engine), COLLATERAL);
        engine.depositCollateralAndMintDsc(COLLATERAL, 5000e18);
        vm.stopPrank();
        assertEq(engine.getHealthFactor(user), 2e18);

        feed.updateAnswer(900e8); // ETH $2,000 -> $900
        // collateral $9,000, adjusted $4,500, debt $5,000 -> HF 0.9
        assertEq(engine.getHealthFactor(user), 0.9e18);
        assertLt(engine.getHealthFactor(user), engine.getMinHealthFactor());
    }

    function testHealthyPositionCannotBeLiquidated() public {
        vm.startPrank(user);
        weth.approve(address(engine), COLLATERAL);
        engine.depositCollateralAndMintDsc(COLLATERAL, 1000e18);
        vm.stopPrank();

        vm.prank(liquidator);
        vm.expectRevert(A18DSCEngine.A18Engine__HealthFactorOk.selector);
        engine.liquidate(user, 100e18);
    }

    function testLiquidationPaysBonusAndImprovesPosition() public {
        // User: 10 WETH, mints 5,000 DSC at $2,000.
        vm.startPrank(user);
        weth.approve(address(engine), COLLATERAL);
        engine.depositCollateralAndMintDsc(COLLATERAL, 5000e18);
        vm.stopPrank();

        // Liquidator opens own healthy position to obtain DSC.
        vm.startPrank(liquidator);
        weth.approve(address(engine), COLLATERAL);
        engine.depositCollateralAndMintDsc(COLLATERAL, 1000e18);
        vm.stopPrank();

        feed.updateAnswer(900e8); // user HF drops to 0.9
        uint256 hfBefore = engine.getHealthFactor(user);
        assertEq(hfBefore, 0.9e18);

        uint256 liquidatorWethBefore = weth.balanceOf(liquidator);
        vm.startPrank(liquidator);
        dsc.approve(address(engine), 1000e18);
        engine.liquidate(user, 1000e18); // cover $1,000 of debt
        vm.stopPrank();

        // Seized = 1000/900 WETH + 10% bonus
        uint256 expectedSeized = engine.getTokenAmountFromUsd(1000e18) * 110 / 100;
        assertEq(weth.balanceOf(liquidator) - liquidatorWethBefore, expectedSeized);
        assertEq(dsc.balanceOf(liquidator), 0); // DSC spent on liquidation
        (uint256 debtAfter,) = engine.getAccountInformation(user);
        assertEq(debtAfter, 4000e18);
        assertEq(engine.getCollateralBalanceOfUser(user), COLLATERAL - expectedSeized);
        // Health factor improved after liquidation
        assertGt(engine.getHealthFactor(user), hfBefore);
    }

    function testBurnAndRedeemFlow() public {
        vm.startPrank(user);
        weth.approve(address(engine), COLLATERAL);
        engine.depositCollateralAndMintDsc(COLLATERAL, 1000e18);

        dsc.approve(address(engine), 400e18);
        engine.burnDsc(400e18);
        assertEq(dsc.balanceOf(user), 600e18);

        uint256 wethBefore = weth.balanceOf(user);
        engine.redeemCollateral(5 ether); // still healthy: $10k collateral vs 600 debt
        assertEq(weth.balanceOf(user) - wethBefore, 5 ether);
        assertEq(engine.getCollateralBalanceOfUser(user), 5 ether);
        vm.stopPrank();
    }

    function testRedeemThatBreaksHealthFactorReverts() public {
        vm.startPrank(user);
        weth.approve(address(engine), COLLATERAL);
        engine.depositCollateralAndMintDsc(COLLATERAL, 9000e18);
        vm.expectRevert(); // redeeming almost everything would break HF
        engine.redeemCollateral(9 ether);
        vm.stopPrank();
    }

    function testOnlyEngineCanMintDsc() public {
        vm.prank(user);
        vm.expectRevert();
        dsc.mint(user, 1e18);
    }
}
