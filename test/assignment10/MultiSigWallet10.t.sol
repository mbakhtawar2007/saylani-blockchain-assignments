// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Test} from "forge-std/Test.sol";
import {MultiSigWallet10} from "../../src/assignment10/MultiSigWallet10.sol";

contract MultiSigWallet10Test is Test {
    MultiSigWallet10 internal wallet;
    address internal owner1 = makeAddr("owner1");
    address internal owner2 = makeAddr("owner2");
    address internal owner3 = makeAddr("owner3");
    address internal outsider = makeAddr("outsider");
    address internal recipient = makeAddr("recipient");

    function setUp() public {
        address[] memory owners = new address[](3);
        owners[0] = owner1;
        owners[1] = owner2;
        owners[2] = owner3;
        wallet = new MultiSigWallet10(owners);
        vm.deal(address(wallet), 10 ether);
    }

    function _submit() internal returns (uint256 txId) {
        vm.prank(owner1);
        txId = wallet.submitTransaction(recipient, 1 ether, "");
    }

    function test_OneApprovalIsInsufficient() public {
        uint256 txId = _submit();
        vm.prank(owner1);
        wallet.approveTransaction(txId);

        vm.prank(owner1);
        vm.expectRevert(
            abi.encodeWithSelector(MultiSigWallet10.MultiSig10__NotEnoughApprovals.selector, 1, 2)
        );
        wallet.executeTransaction(txId);
        assertEq(recipient.balance, 0);
    }

    function test_TwoDistinctApprovalsExecutePayment() public {
        uint256 txId = _submit();
        vm.prank(owner1);
        wallet.approveTransaction(txId);
        vm.prank(owner2);
        wallet.approveTransaction(txId);

        vm.prank(owner3);
        wallet.executeTransaction(txId);
        assertEq(recipient.balance, 1 ether);
        assertEq(address(wallet).balance, 9 ether);
    }

    function test_CompletedPaymentExecutesOnlyOnce() public {
        uint256 txId = _submit();
        vm.prank(owner1);
        wallet.approveTransaction(txId);
        vm.prank(owner2);
        wallet.approveTransaction(txId);
        vm.prank(owner1);
        wallet.executeTransaction(txId);

        vm.prank(owner2);
        vm.expectRevert(MultiSigWallet10.MultiSig10__AlreadyExecuted.selector);
        wallet.executeTransaction(txId);
        assertEq(recipient.balance, 1 ether, "paid exactly once");
    }

    function test_SameOwnerCannotApproveTwice() public {
        uint256 txId = _submit();
        vm.prank(owner1);
        wallet.approveTransaction(txId);
        vm.prank(owner1);
        vm.expectRevert(MultiSigWallet10.MultiSig10__AlreadyApproved.selector);
        wallet.approveTransaction(txId);
    }

    function test_NonOwnerCannotSubmitApproveOrExecute() public {
        vm.prank(outsider);
        vm.expectRevert(MultiSigWallet10.MultiSig10__NotOwner.selector);
        wallet.submitTransaction(recipient, 1 ether, "");

        uint256 txId = _submit();
        vm.prank(outsider);
        vm.expectRevert(MultiSigWallet10.MultiSig10__NotOwner.selector);
        wallet.approveTransaction(txId);

        vm.prank(owner1);
        wallet.approveTransaction(txId);
        vm.prank(owner2);
        wallet.approveTransaction(txId);
        vm.prank(outsider);
        vm.expectRevert(MultiSigWallet10.MultiSig10__NotOwner.selector);
        wallet.executeTransaction(txId);
    }
}
