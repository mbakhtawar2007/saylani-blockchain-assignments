// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {Test} from "forge-std/Test.sol";
import {A21BridgeToken} from "../../src/assignment21/A21BridgeToken.sol";
import {A21SourceBridge} from "../../src/assignment21/A21SourceBridge.sol";
import {A21DestinationBridge} from "../../src/assignment21/A21DestinationBridge.sol";

contract A21CustomBridgeTest is Test {
    // Two token/bridge pairs simulate the two chains.
    A21BridgeToken sourceToken;
    A21SourceBridge sourceBridge;
    A21BridgeToken destToken;
    A21DestinationBridge destBridge;

    address user = makeAddr("user");
    address recipient = makeAddr("recipient");
    address relayer = makeAddr("relayer"); // backend relayer EOA
    address attacker = makeAddr("attacker");

    function setUp() public {
        sourceToken = new A21BridgeToken("Bridge Token", "BRG");
        sourceBridge = new A21SourceBridge(address(sourceToken));
        destToken = new A21BridgeToken("Bridge Token", "BRG");
        destBridge = new A21DestinationBridge(address(destToken), relayer);

        sourceToken.setBurner(address(sourceBridge), true);
        destToken.setMinter(address(destBridge), true);
        sourceToken.setMinter(address(this), true);
        sourceToken.mint(user, 1000e18);
    }

    function _initiate(uint256 amount) internal returns (bytes32 transferId) {
        vm.startPrank(user);
        sourceToken.approve(address(sourceBridge), amount);
        transferId = sourceBridge.initiateTransfer(recipient, amount);
        vm.stopPrank();
    }

    function testFullBridgeFlowBalances() public {
        bytes32 transferId = _initiate(250e18);

        // Burned on source, not yet minted on destination
        assertEq(sourceToken.balanceOf(user), 750e18);
        assertEq(sourceToken.totalSupply(), 750e18);
        assertEq(destToken.balanceOf(recipient), 0);
        assertFalse(destBridge.processed(transferId));

        // Backend relayer relays the confirmed transfer
        vm.prank(relayer);
        destBridge.processTransfer(transferId, recipient, 250e18);

        assertEq(destToken.balanceOf(recipient), 250e18);
        assertEq(destToken.totalSupply(), 250e18);
        assertTrue(destBridge.processed(transferId));
        // Amounts match across chains: burned 250 == minted 250
        assertEq(1000e18 - sourceToken.totalSupply(), destToken.totalSupply());
    }

    function testReplayReverts() public {
        bytes32 transferId = _initiate(100e18);
        vm.startPrank(relayer);
        destBridge.processTransfer(transferId, recipient, 100e18);
        vm.expectRevert(
            abi.encodeWithSelector(A21DestinationBridge.A21Dest__AlreadyProcessed.selector, transferId)
        );
        destBridge.processTransfer(transferId, recipient, 100e18);
        vm.stopPrank();
        assertEq(destToken.balanceOf(recipient), 100e18); // minted once only
    }

    function testNonRelayerCannotProcess() public {
        bytes32 transferId = _initiate(100e18);
        vm.prank(attacker);
        vm.expectRevert(A21DestinationBridge.A21Dest__NotRelayer.selector);
        destBridge.processTransfer(transferId, attacker, 100e18);
        assertEq(destToken.balanceOf(attacker), 0);
        assertFalse(destBridge.processed(transferId));
    }

    function testEachTransferHasUniqueId() public {
        bytes32 first = _initiate(100e18);
        bytes32 second = _initiate(100e18); // same user/recipient/amount
        assertTrue(first != second);
        vm.startPrank(relayer);
        destBridge.processTransfer(first, recipient, 100e18);
        destBridge.processTransfer(second, recipient, 100e18);
        vm.stopPrank();
        assertEq(destToken.balanceOf(recipient), 200e18);
    }

    function testSourceRecordStored() public {
        bytes32 transferId = _initiate(123e18);
        (address sender, address to, uint256 amount, bool exists) = sourceBridge.transfers(transferId);
        assertEq(sender, user);
        assertEq(to, recipient);
        assertEq(amount, 123e18);
        assertTrue(exists);
    }

    function testZeroAmountAndZeroRecipientRevert() public {
        vm.startPrank(user);
        sourceToken.approve(address(sourceBridge), 10e18);
        vm.expectRevert(A21SourceBridge.A21Source__ZeroAmount.selector);
        sourceBridge.initiateTransfer(recipient, 0);
        vm.expectRevert(A21SourceBridge.A21Source__ZeroAddress.selector);
        sourceBridge.initiateTransfer(address(0), 10e18);
        vm.stopPrank();

        vm.startPrank(relayer);
        vm.expectRevert(A21DestinationBridge.A21Dest__ZeroAmount.selector);
        destBridge.processTransfer(keccak256("x"), recipient, 0);
        vm.expectRevert(A21DestinationBridge.A21Dest__ZeroAddress.selector);
        destBridge.processTransfer(keccak256("x"), address(0), 1e18);
        vm.stopPrank();
    }

    function testRelayerCanBeRotatedByOwner() public {
        address newRelayer = makeAddr("newRelayer");
        destBridge.setRelayer(newRelayer);
        bytes32 transferId = _initiate(50e18);

        vm.prank(relayer); // old relayer no longer authorized
        vm.expectRevert(A21DestinationBridge.A21Dest__NotRelayer.selector);
        destBridge.processTransfer(transferId, recipient, 50e18);

        vm.prank(newRelayer);
        destBridge.processTransfer(transferId, recipient, 50e18);
        assertEq(destToken.balanceOf(recipient), 50e18);
    }
}
