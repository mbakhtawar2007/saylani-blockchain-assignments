// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {Test} from "forge-std/Test.sol";
import {ERC1967Proxy} from "@openzeppelin/contracts/proxy/ERC1967/ERC1967Proxy.sol";
import {A19StableCoin} from "../../src/assignment19/A19StableCoin.sol";
import {A19EngineV1} from "../../src/assignment19/A19EngineV1.sol";
import {A19EngineV2} from "../../src/assignment19/A19EngineV2.sol";
import {A19MockWETH, A19MockV3Aggregator} from "../../src/assignment19/A19Mocks.sol";

contract A19UUPSFeeUpgradeTest is Test {
    A19MockWETH weth;
    A19MockV3Aggregator feed;
    A19StableCoin stable;
    A19EngineV1 engine; // proxy, viewed through V1 ABI
    address proxyAddress;

    address owner = makeAddr("owner");
    address treasury = makeAddr("treasury");
    address borrower = makeAddr("borrower");

    uint256 constant COLLATERAL = 10 ether; // $20,000 at $2,000/ETH

    function setUp() public {
        weth = new A19MockWETH();
        feed = new A19MockV3Aggregator(8, 2000e8);
        stable = new A19StableCoin();

        A19EngineV1 implV1 = new A19EngineV1();
        bytes memory initData = abi.encodeCall(
            A19EngineV1.initialize, (address(weth), address(feed), address(stable), treasury, owner)
        );
        ERC1967Proxy proxy = new ERC1967Proxy(address(implV1), initData);
        proxyAddress = address(proxy);
        engine = A19EngineV1(proxyAddress);

        // Stablecoin mint/burn permission points at the PROXY, so it survives upgrade.
        stable.transferOwnership(proxyAddress);

        weth.mint(borrower, 100 ether);
    }

    function _openPosition() internal {
        vm.startPrank(borrower);
        weth.approve(proxyAddress, COLLATERAL);
        engine.depositCollateralAndMint(COLLATERAL, 1000e18);
        vm.stopPrank();
    }

    function _upgradeToV2() internal returns (A19EngineV2) {
        A19EngineV2 implV2 = new A19EngineV2();
        vm.prank(owner);
        engine.upgradeToAndCall(address(implV2), "");
        return A19EngineV2(proxyAddress);
    }

    function testV1MintingIsFeeFree() public {
        assertEq(engine.version(), 1);
        assertEq(engine.mintFee(), 0);
        _openPosition();
        assertEq(stable.balanceOf(borrower), 1000e18); // full amount, no fee deducted
        assertEq(stable.balanceOf(treasury), 0);
        assertEq(engine.getDebtOf(borrower), 1000e18);
        assertEq(engine.getCollateralOf(borrower), COLLATERAL);
    }

    function testUpgradePreservesProxyCollateralAndDebt() public {
        _openPosition();
        uint256 hfBefore = engine.getHealthFactor(borrower);

        A19EngineV2 engineV2 = _upgradeToV2();

        // Same proxy address, now running V2 logic
        assertEq(address(engineV2), proxyAddress);
        assertEq(engineV2.version(), 2);
        assertEq(engineV2.mintFee(), 1e18);
        // Position preserved exactly
        assertEq(engineV2.getCollateralOf(borrower), COLLATERAL);
        assertEq(engineV2.getDebtOf(borrower), 1000e18);
        assertEq(engineV2.getHealthFactor(borrower), hfBefore);
        assertEq(stable.balanceOf(borrower), 1000e18);
        assertEq(engineV2.getTreasury(), treasury);
        assertEq(engineV2.owner(), owner);
        // Collateral physically still held by the proxy
        assertEq(weth.balanceOf(proxyAddress), COLLATERAL);
    }

    function testV2MintChargesFlatOneDollarFeeToTreasury() public {
        _openPosition();
        A19EngineV2 engineV2 = _upgradeToV2();

        vm.prank(borrower);
        engineV2.mint(100e18);

        // Fee deducted from proceeds: borrower +99, treasury +1 ($1), debt +100
        assertEq(stable.balanceOf(borrower), 1000e18 + 99e18);
        assertEq(stable.balanceOf(treasury), 1e18);
        assertEq(engineV2.getDebtOf(borrower), 1100e18);

        // Fee is flat per mint, not proportional: minting 50 costs another $1
        vm.prank(borrower);
        engineV2.mint(50e18);
        assertEq(stable.balanceOf(treasury), 2e18);
        assertEq(stable.balanceOf(borrower), 1099e18 + 49e18);
        assertEq(engineV2.getDebtOf(borrower), 1150e18);
    }

    function testV2MintAtOrBelowFeeReverts() public {
        _openPosition();
        A19EngineV2 engineV2 = _upgradeToV2();
        vm.startPrank(borrower);
        vm.expectRevert(A19EngineV1.A19Engine__MintAmountNotAboveFee.selector);
        engineV2.mint(1e18); // exactly the fee: nothing left for borrower
        vm.expectRevert(A19EngineV1.A19Engine__MintAmountNotAboveFee.selector);
        engineV2.mint(0.5e18);
        vm.stopPrank();
        assertEq(stable.balanceOf(treasury), 0);
    }

    function testOnlyOwnerCanUpgrade() public {
        A19EngineV2 implV2 = new A19EngineV2();
        vm.prank(borrower);
        vm.expectRevert(A19EngineV1.A19Engine__NotOwner.selector);
        engine.upgradeToAndCall(address(implV2), "");
        assertEq(engine.version(), 1);
    }

    function testCannotReinitializeAfterUpgrade() public {
        _openPosition();
        _upgradeToV2();
        vm.expectRevert();
        engine.initialize(address(weth), address(feed), address(stable), treasury, borrower);
    }

    function testBurnAndRedeemStillWorkAfterUpgrade() public {
        _openPosition();
        A19EngineV2 engineV2 = _upgradeToV2();
        vm.startPrank(borrower);
        stable.approve(proxyAddress, 400e18);
        engineV2.burn(400e18);
        engineV2.redeemCollateral(5 ether);
        vm.stopPrank();
        assertEq(engineV2.getDebtOf(borrower), 600e18);
        assertEq(engineV2.getCollateralOf(borrower), 5 ether);
        assertEq(stable.balanceOf(borrower), 600e18);
    }

    function testMintBeyondCollateralRevertsInBothVersions() public {
        vm.startPrank(borrower);
        weth.approve(proxyAddress, COLLATERAL);
        engine.depositCollateral(COLLATERAL);
        vm.expectRevert(); // max debt 10,000
        engine.mint(10_001e18);
        vm.stopPrank();

        A19EngineV2 engineV2 = _upgradeToV2();
        vm.prank(borrower);
        vm.expectRevert();
        engineV2.mint(10_001e18);
    }
}
