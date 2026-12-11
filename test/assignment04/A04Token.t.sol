// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Test} from "forge-std/Test.sol";
import {A04Token} from "../../src/assignment04/A04Token.sol";
import {IERC20Errors} from "@openzeppelin/contracts/interfaces/draft-IERC6093.sol";

contract A04TokenTest is Test {
    A04Token internal token;
    address internal alice = makeAddr("alice"); // wallet 1 (deployer holds supply)
    address internal bob = makeAddr("bob"); // wallet 2
    address internal spender = makeAddr("spender");

    function setUp() public {
        vm.prank(alice);
        token = new A04Token("Bakhtawar Token", "BKT", 1000);
    }

    function test_InitialSupplyMintedToDeployer() public view {
        assertEq(token.name(), "Bakhtawar Token");
        assertEq(token.symbol(), "BKT");
        assertEq(token.decimals(), 18);
        assertEq(token.totalSupply(), 1000 ether);
        assertEq(token.balanceOf(alice), 1000 ether);
        assertEq(token.balanceOf(bob), 0);
    }

    function test_TransferBetweenTwoWallets() public {
        vm.prank(alice);
        assertTrue(token.transfer(bob, 250 ether));

        assertEq(token.balanceOf(alice), 750 ether);
        assertEq(token.balanceOf(bob), 250 ether);
        assertEq(token.totalSupply(), 1000 ether); // transfer mints/burns nothing
    }

    function test_TransferMoreThanBalanceReverts() public {
        vm.prank(bob); // bob holds nothing
        vm.expectRevert(
            abi.encodeWithSelector(IERC20Errors.ERC20InsufficientBalance.selector, bob, 0, 1 ether)
        );
        token.transfer(alice, 1 ether);
    }

    function test_ApproveThenTransferFromLimitedAmount() public {
        // Alice allows the spender to move at most 100 BKT of her tokens.
        vm.prank(alice);
        assertTrue(token.approve(spender, 100 ether));
        assertEq(token.allowance(alice, spender), 100 ether);

        // Spender moves 60 of the approved 100 to bob.
        vm.prank(spender);
        assertTrue(token.transferFrom(alice, bob, 60 ether));

        assertEq(token.balanceOf(alice), 940 ether);
        assertEq(token.balanceOf(bob), 60 ether);
        // Remaining allowance is reduced by exactly what was spent.
        assertEq(token.allowance(alice, spender), 40 ether);
    }

    function test_TransferFromBeyondAllowanceReverts() public {
        vm.prank(alice);
        token.approve(spender, 100 ether);

        vm.prank(spender);
        vm.expectRevert(
            abi.encodeWithSelector(IERC20Errors.ERC20InsufficientAllowance.selector, spender, 100 ether, 101 ether)
        );
        token.transferFrom(alice, bob, 101 ether);

        // Nothing moved.
        assertEq(token.balanceOf(alice), 1000 ether);
        assertEq(token.balanceOf(bob), 0);
    }

    function test_TransferFromWithoutAnyApprovalReverts() public {
        vm.prank(spender);
        vm.expectRevert(
            abi.encodeWithSelector(IERC20Errors.ERC20InsufficientAllowance.selector, spender, 0, 1 ether)
        );
        token.transferFrom(alice, bob, 1 ether);
    }

    function test_AllowanceIsFullyConsumedAcrossTwoSpends() public {
        vm.prank(alice);
        token.approve(spender, 100 ether);

        vm.startPrank(spender);
        token.transferFrom(alice, bob, 70 ether);
        token.transferFrom(alice, bob, 30 ether);
        vm.stopPrank();

        assertEq(token.allowance(alice, spender), 0);
        assertEq(token.balanceOf(bob), 100 ether);

        // A third spend of even 1 wei now reverts: the limit is exhausted.
        vm.prank(spender);
        vm.expectRevert(
            abi.encodeWithSelector(IERC20Errors.ERC20InsufficientAllowance.selector, spender, 0, 1)
        );
        token.transferFrom(alice, bob, 1);
    }
}
