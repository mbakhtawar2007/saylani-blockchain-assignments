// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Test} from "forge-std/Test.sol";
import {DecentralizedLottery09} from "../../src/assignment09/DecentralizedLottery09.sol";
import {MockUSDC09} from "../../src/assignment09/MockUSDC09.sol";
import {MockVRFCoordinator09} from "../../src/assignment09/MockVRFCoordinator09.sol";

contract DecentralizedLottery09Test is Test {
    MockUSDC09 internal usdc;
    MockVRFCoordinator09 internal coordinator;
    DecentralizedLottery09 internal lottery;

    uint256 internal constant ENTRY_FEE = 10e6; // 10 mUSDC (6 decimals)
    uint256 internal constant INTERVAL = 1 days;

    address internal alice = makeAddr("alice");
    address internal bob = makeAddr("bob");
    address internal carol = makeAddr("carol");

    function setUp() public {
        usdc = new MockUSDC09();
        coordinator = new MockVRFCoordinator09();
        lottery = new DecentralizedLottery09(
            address(usdc),
            address(coordinator),
            bytes32(uint256(1)), // dummy key hash for the mock
            1, // dummy subscription id for the mock
            500_000,
            ENTRY_FEE,
            INTERVAL
        );
        address[3] memory players = [alice, bob, carol];
        for (uint256 i = 0; i < players.length; i++) {
            usdc.mint(players[i], 100e6);
            vm.prank(players[i]);
            usdc.approve(address(lottery), type(uint256).max);
        }
    }

    function _enter(address player) internal {
        vm.prank(player);
        lottery.enterLottery();
    }

    function test_EntryPullsFeeIntoPot() public {
        _enter(alice);
        _enter(bob);
        assertEq(lottery.getPot(), 2 * ENTRY_FEE);
        assertEq(usdc.balanceOf(alice), 100e6 - ENTRY_FEE);
        assertEq(lottery.getPlayers().length, 2);
        assertEq(uint256(lottery.state()), uint256(DecentralizedLottery09.LotteryState.OPEN));
    }

    function test_CheckUpkeepFalseBeforeInterval() public {
        _enter(alice);
        (bool needed,) = lottery.checkUpkeep("");
        assertFalse(needed, "upkeep must be false before the entry period ends");

        vm.warp(block.timestamp + INTERVAL - 1);
        (needed,) = lottery.checkUpkeep("");
        assertFalse(needed);

        vm.warp(block.timestamp + 1);
        (needed,) = lottery.checkUpkeep("");
        assertTrue(needed, "upkeep must be true once the period has ended");
    }

    function test_PerformUpkeepRevertsBeforeInterval() public {
        _enter(alice);
        vm.expectRevert();
        lottery.performUpkeep("");
    }

    function test_PerformUpkeepRequestsRandomnessAndClosesEntries() public {
        _enter(alice);
        _enter(bob);
        vm.warp(block.timestamp + INTERVAL);

        vm.expectEmit(true, true, false, false);
        emit DecentralizedLottery09.RequestedWinner(1, 1);
        lottery.performUpkeep("");

        assertEq(uint256(lottery.state()), uint256(DecentralizedLottery09.LotteryState.CALCULATING));

        // Entries are rejected while the draw is being calculated.
        vm.prank(carol);
        vm.expectRevert(DecentralizedLottery09.Lottery09__NotOpen.selector);
        lottery.enterLottery();
    }

    function test_FulfillmentPaysWinnerPotAndOpensNextRound() public {
        _enter(alice);
        _enter(bob);
        _enter(carol);
        vm.warp(block.timestamp + INTERVAL);
        lottery.performUpkeep("");

        uint256 bobBefore = usdc.balanceOf(bob);
        // Word 4 % 3 players == index 1 == bob.
        coordinator.fulfill(1, 4);

        assertEq(lottery.recentWinner(), bob);
        assertEq(usdc.balanceOf(bob), bobBefore + 3 * ENTRY_FEE, "winner receives the whole pot");
        assertEq(lottery.getPot(), 0);
        assertEq(lottery.getPlayers().length, 0, "players reset");
        assertEq(lottery.round(), 2, "next round opened");
        assertEq(uint256(lottery.state()), uint256(DecentralizedLottery09.LotteryState.OPEN));

        // The next round accepts entries again.
        _enter(alice);
        assertEq(lottery.getPlayers().length, 1);
        (bool needed,) = lottery.checkUpkeep("");
        assertFalse(needed, "new round timer restarted");
    }

    function test_OnlyCoordinatorCanFulfill() public {
        _enter(alice);
        vm.warp(block.timestamp + INTERVAL);
        lottery.performUpkeep("");

        uint256[] memory words = new uint256[](1);
        words[0] = 0;
        vm.prank(alice);
        vm.expectRevert(DecentralizedLottery09.Lottery09__OnlyCoordinator.selector);
        lottery.rawFulfillRandomWords(1, words);
    }
}
