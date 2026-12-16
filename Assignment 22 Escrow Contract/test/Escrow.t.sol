// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Test} from "forge-std/Test.sol";
import {Escrow} from "../src/Escrow.sol";

contract EscrowTest is Test {
    Escrow internal escrow;
    address internal buyer = makeAddr("buyer");
    address internal seller = makeAddr("seller");
    address internal other = makeAddr("other");

    function setUp() public {
        vm.deal(buyer, 10 ether);
        vm.prank(buyer);
        escrow = new Escrow{value: 2 ether}(seller);
    }

    function testDepositIsRecorded() public view {
        assertEq(escrow.buyer(), buyer);
        assertEq(escrow.seller(), seller);
        assertEq(escrow.amount(), 2 ether);
        assertEq(address(escrow).balance, 2 ether);
        assertFalse(escrow.completed());
    }

    function testReleasePaysSeller() public {
        vm.prank(buyer);
        escrow.release();

        assertEq(seller.balance, 2 ether);
        assertEq(address(escrow).balance, 0);
        assertTrue(escrow.completed());
    }

    function testRefundReturnsToBuyer() public {
        uint256 buyerBalanceBefore = buyer.balance;

        vm.prank(buyer);
        escrow.refund();

        assertEq(buyer.balance, buyerBalanceBefore + 2 ether);
        assertEq(address(escrow).balance, 0);
        assertTrue(escrow.completed());
    }

    function testNonBuyerCannotRelease() public {
        vm.prank(other);
        vm.expectRevert("Only buyer can release");
        escrow.release();
    }

    function testNonBuyerCannotRefund() public {
        vm.prank(seller);
        vm.expectRevert("Only buyer can refund");
        escrow.refund();
    }

    function testCannotReleaseTwice() public {
        vm.prank(buyer);
        escrow.release();

        vm.prank(buyer);
        vm.expectRevert("Already completed");
        escrow.release();
    }

    function testRefundAfterReleaseFails() public {
        vm.prank(buyer);
        escrow.release();

        vm.prank(buyer);
        vm.expectRevert("Already completed");
        escrow.refund();
    }
}
