// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Test} from "forge-std/Test.sol";
import {AuthorizationToken13} from "../../src/assignment13/AuthorizationToken13.sol";

contract AuthorizationToken13Test is Test {
    AuthorizationToken13 internal token;

    // Known TEST private keys (never use for real funds).
    uint256 internal constant HOLDER_KEY = 0xCAFE;
    address internal holder;
    address internal recipient = makeAddr("recipient");
    address internal relayer = makeAddr("relayer"); // second wallet, pays gas

    uint256 internal constant VALUE = 25e6; // 25 AUTH (6 decimals)
    bytes32 internal constant NONCE = keccak256("unique-nonce-1");

    function setUp() public {
        token = new AuthorizationToken13();
        holder = vm.addr(HOLDER_KEY);
        token.mint(holder, 100e6);
        vm.warp(1_000_000);
    }

    function _signTransfer(uint256 validAfter, uint256 validBefore, bytes32 nonce)
        internal
        view
        returns (uint8 v, bytes32 r, bytes32 s)
    {
        bytes32 digest = token.hashTransferAuthorization(holder, recipient, VALUE, validAfter, validBefore, nonce);
        return vm.sign(HOLDER_KEY, digest);
    }

    function test_RelayerSubmitsHoldersAuthorization() public {
        uint256 validAfter = block.timestamp - 1;
        uint256 validBefore = block.timestamp + 1 hours;
        (uint8 v, bytes32 r, bytes32 s) = _signTransfer(validAfter, validBefore, NONCE);

        // The relayer (not the holder) sends the transaction and pays gas.
        vm.prank(relayer);
        token.transferWithAuthorization(holder, recipient, VALUE, validAfter, validBefore, NONCE, v, r, s);

        assertEq(token.balanceOf(recipient), VALUE);
        assertEq(token.balanceOf(holder), 100e6 - VALUE);
        assertTrue(token.authorizationState(holder, NONCE));
    }

    function test_AuthorizationWorksOnlyOnce() public {
        uint256 validAfter = block.timestamp - 1;
        uint256 validBefore = block.timestamp + 1 hours;
        (uint8 v, bytes32 r, bytes32 s) = _signTransfer(validAfter, validBefore, NONCE);

        vm.prank(relayer);
        token.transferWithAuthorization(holder, recipient, VALUE, validAfter, validBefore, NONCE, v, r, s);

        // Replaying the exact same authorization (same nonce) reverts.
        vm.prank(relayer);
        vm.expectRevert(AuthorizationToken13.Authorization13__AuthorizationAlreadyUsed.selector);
        token.transferWithAuthorization(holder, recipient, VALUE, validAfter, validBefore, NONCE, v, r, s);
        assertEq(token.balanceOf(recipient), VALUE, "paid exactly once");
    }

    function test_ExpiredAuthorizationReverts() public {
        uint256 validAfter = block.timestamp - 2 hours;
        uint256 validBefore = block.timestamp - 1; // already expired
        (uint8 v, bytes32 r, bytes32 s) = _signTransfer(validAfter, validBefore, NONCE);

        vm.prank(relayer);
        vm.expectRevert(AuthorizationToken13.Authorization13__AuthorizationExpired.selector);
        token.transferWithAuthorization(holder, recipient, VALUE, validAfter, validBefore, NONCE, v, r, s);
    }

    function test_NotYetValidAuthorizationReverts() public {
        uint256 validAfter = block.timestamp + 1 hours; // not valid yet
        uint256 validBefore = block.timestamp + 2 hours;
        (uint8 v, bytes32 r, bytes32 s) = _signTransfer(validAfter, validBefore, NONCE);

        vm.prank(relayer);
        vm.expectRevert(AuthorizationToken13.Authorization13__AuthorizationNotYetValid.selector);
        token.transferWithAuthorization(holder, recipient, VALUE, validAfter, validBefore, NONCE, v, r, s);

        // Inside the window the same authorization succeeds.
        vm.warp(validAfter + 1);
        vm.prank(relayer);
        token.transferWithAuthorization(holder, recipient, VALUE, validAfter, validBefore, NONCE, v, r, s);
        assertEq(token.balanceOf(recipient), VALUE);
    }

    function test_TamperedAmountReverts() public {
        uint256 validAfter = block.timestamp - 1;
        uint256 validBefore = block.timestamp + 1 hours;
        (uint8 v, bytes32 r, bytes32 s) = _signTransfer(validAfter, validBefore, NONCE);

        vm.prank(relayer);
        vm.expectRevert(AuthorizationToken13.Authorization13__InvalidSignature.selector);
        token.transferWithAuthorization(holder, recipient, VALUE * 2, validAfter, validBefore, NONCE, v, r, s);
    }

    function test_ReceiveWithAuthorizationOnlyPayeeSubmits() public {
        uint256 validAfter = block.timestamp - 1;
        uint256 validBefore = block.timestamp + 1 hours;
        bytes32 digest = token.hashReceiveAuthorization(holder, recipient, VALUE, validAfter, validBefore, NONCE);
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(HOLDER_KEY, digest);

        vm.prank(relayer);
        vm.expectRevert(AuthorizationToken13.Authorization13__CallerMustBePayee.selector);
        token.receiveWithAuthorization(holder, recipient, VALUE, validAfter, validBefore, NONCE, v, r, s);

        vm.prank(recipient);
        token.receiveWithAuthorization(holder, recipient, VALUE, validAfter, validBefore, NONCE, v, r, s);
        assertEq(token.balanceOf(recipient), VALUE);
    }
}
