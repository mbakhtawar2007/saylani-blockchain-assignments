// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Test} from "forge-std/Test.sol";
import {WrappedEtherA17} from "../../src/assignment17/WrappedEtherA17.sol";

contract Assignment17WETHTest is Test {
    WrappedEtherA17 internal weth;
    address internal alice = makeAddr("alice");
    address internal bob = makeAddr("bob");

    function setUp() public {
        weth = new WrappedEtherA17();
        vm.deal(alice, 10 ether);
        vm.deal(bob, 10 ether);
    }

    /// Deposit mints WETH 1:1 and the ETH stays in the contract as backing.
    function test_DepositMintsOneToOne() public {
        vm.prank(alice);
        weth.deposit{value: 3 ether}();

        assertEq(weth.balanceOf(alice), 3 ether, "3 ETH in = 3 WETH minted");
        assertEq(weth.totalSupply(), 3 ether);
        assertEq(address(weth).balance, 3 ether, "contract holds the deposited ETH");
        assertEq(alice.balance, 7 ether);
        assertEq(weth.name(), "Wrapped Ether");
        assertEq(weth.symbol(), "WETH");
        assertEq(weth.decimals(), 18);
    }

    /// Partial unwrap: burn part of the WETH, get that much ETH back,
    /// the rest stays wrapped and backed.
    function test_PartialWithdraw() public {
        vm.startPrank(alice);
        weth.deposit{value: 3 ether}();
        weth.withdraw(1.25 ether);
        vm.stopPrank();

        assertEq(weth.balanceOf(alice), 1.75 ether, "remaining WETH");
        assertEq(alice.balance, 10 ether - 3 ether + 1.25 ether, "ETH returned 1:1");
        assertEq(weth.totalSupply(), 1.75 ether);
        assertEq(address(weth).balance, 1.75 ether, "backing shrinks with supply");
    }

    /// Full unwrap returns every wei.
    function test_FullWithdraw() public {
        vm.startPrank(alice);
        weth.deposit{value: 2 ether}();
        weth.withdraw(2 ether);
        vm.stopPrank();

        assertEq(weth.balanceOf(alice), 0);
        assertEq(weth.totalSupply(), 0);
        assertEq(address(weth).balance, 0);
        assertEq(alice.balance, 10 ether);
    }

    /// Sending plain ETH to the contract (receive()) also deposits.
    function test_ReceiveFallbackDeposits() public {
        vm.prank(alice);
        (bool success,) = address(weth).call{value: 1.5 ether}("");

        assertTrue(success);
        assertEq(weth.balanceOf(alice), 1.5 ether, "receive() should mint WETH to sender");
        assertEq(address(weth).balance, 1.5 ether);
        assertEq(weth.totalSupply(), 1.5 ether);
    }

    /// WETH is a normal ERC-20: it can be transferred, and the new holder
    /// can unwrap it for ETH.
    function test_TransferThenWithdrawByRecipient() public {
        vm.startPrank(alice);
        weth.deposit{value: 4 ether}();
        weth.transfer(bob, 1.5 ether);
        vm.stopPrank();

        assertEq(weth.balanceOf(alice), 2.5 ether);
        assertEq(weth.balanceOf(bob), 1.5 ether);

        vm.prank(bob);
        weth.withdraw(1.5 ether);
        assertEq(bob.balance, 11.5 ether, "bob unwraps alice's wrapped ETH");
        assertEq(weth.totalSupply(), 2.5 ether);
        assertEq(address(weth).balance, 2.5 ether);
    }

    /// Backing invariant with several depositors: contract ETH == totalSupply.
    function test_BackingInvariantAcrossUsers() public {
        vm.prank(alice);
        weth.deposit{value: 2 ether}();
        vm.prank(bob);
        weth.deposit{value: 5 ether}();
        vm.prank(alice);
        weth.withdraw(0.5 ether);

        assertEq(weth.totalSupply(), 6.5 ether);
        assertEq(address(weth).balance, weth.totalSupply(), "every WETH backed by 1 wei");
    }

    /// Withdrawing more WETH than held reverts; balances unchanged.
    function test_OverWithdrawReverts() public {
        vm.startPrank(alice);
        weth.deposit{value: 1 ether}();

        vm.expectRevert(); // ERC20InsufficientBalance
        weth.withdraw(1 ether + 1 wei);
        vm.stopPrank();

        assertEq(weth.balanceOf(alice), 1 ether);
        assertEq(address(weth).balance, 1 ether);
    }

    /// Withdrawing with no WETH at all reverts too.
    function test_WithdrawWithoutBalanceReverts() public {
        vm.prank(bob);
        vm.expectRevert();
        weth.withdraw(1 ether);
    }

    /// Zero-value deposits revert.
    function test_ZeroDepositReverts() public {
        vm.prank(alice);
        vm.expectRevert(WrappedEtherA17.ZeroDeposit.selector);
        weth.deposit{value: 0}();
    }
}
