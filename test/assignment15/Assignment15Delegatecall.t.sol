// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Test} from "forge-std/Test.sol";
import {DelegateCallerA15} from "../../src/assignment15/DelegateCallerA15.sol";
import {DelegateLogicB15} from "../../src/assignment15/DelegateLogicB15.sol";

contract Assignment15DelegatecallTest is Test {
    DelegateCallerA15 internal a;
    DelegateLogicB15 internal b;
    address internal user = makeAddr("user");

    function setUp() public {
        b = new DelegateLogicB15(); // B.number starts at 111
        a = new DelegateCallerA15(address(b)); // A.number starts at 0
    }

    /// Fact 1: A's storage changes when B's code runs via delegatecall.
    function test_DelegatecallWritesToAStorage() public {
        vm.prank(user);
        (bool success, uint256 returned) = a.delegateSetNumber(777);

        assertTrue(success);
        assertEq(returned, 777, "A should decode the value B's code returned");
        assertEq(a.number(), 777, "A.number (slot 0 of A) should be updated");
    }

    /// Fact 2: B's own storage does NOT change.
    function test_DelegatecallLeavesBStorageUntouched() public {
        vm.prank(user);
        a.delegateSetNumber(777);

        assertEq(b.number(), 111, "B.number must keep its constructor value");
        assertEq(b.lastSender(), address(0), "B.lastSender must stay unset");
        assertEq(b.contextAddress(), address(0), "B.contextAddress must stay unset");
    }

    /// Fact 3: delegated code sees the ORIGINAL caller as msg.sender
    /// (not contract A, unlike a plain call), and address(this) is A.
    function test_DelegatecallPreservesOriginalMsgSender() public {
        vm.prank(user);
        a.delegateSetNumber(777);

        assertEq(a.lastSender(), user, "msg.sender inside delegated code = original caller");
        assertTrue(a.lastSender() != address(a), "msg.sender must NOT be A (that is call() behaviour)");
        assertEq(a.contextAddress(), address(a), "address(this) inside delegated code = A");
    }

    /// All three facts together, verified at the raw storage-slot level.
    function test_StorageSlotsAfterDelegatecall() public {
        vm.prank(user);
        a.delegateSetNumber(4242);

        // A's slots 0/1/2 hold the writes from B's code.
        assertEq(uint256(vm.load(address(a), bytes32(uint256(0)))), 4242, "A slot 0 = number");
        assertEq(
            address(uint160(uint256(vm.load(address(a), bytes32(uint256(1)))))),
            user,
            "A slot 1 = lastSender (original caller)"
        );
        assertEq(
            address(uint160(uint256(vm.load(address(a), bytes32(uint256(2)))))),
            address(a),
            "A slot 2 = contextAddress (A itself)"
        );

        // B's slots are exactly as its constructor left them.
        assertEq(uint256(vm.load(address(b), bytes32(uint256(0)))), 111, "B slot 0 unchanged");
        assertEq(uint256(vm.load(address(b), bytes32(uint256(1)))), 0, "B slot 1 unchanged");
        assertEq(uint256(vm.load(address(b), bytes32(uint256(2)))), 0, "B slot 2 unchanged");
    }

    /// Contrast: calling B directly DOES write B's storage, with the direct
    /// caller as msg.sender and B as address(this).
    function test_DirectCallToBWritesB() public {
        vm.prank(user);
        b.setNumber(555);

        assertEq(b.number(), 555);
        assertEq(b.lastSender(), user);
        assertEq(b.contextAddress(), address(b));
        assertEq(a.number(), 0, "A is untouched by a direct call to B");
    }

    /// A revert inside delegated code surfaces as success=false; A survives
    /// and its storage is unchanged.
    function test_RevertingDelegatecallReturnsFalse() public {
        vm.prank(user);
        a.delegateSetNumber(10);

        (bool success, bytes memory returnData) = a.delegateRevertingFunction();

        assertFalse(success);
        assertEq(a.number(), 10, "failed delegatecall must not change A.number");
        bytes memory expected = abi.encodeWithSelector(DelegateLogicB15.LogicAlwaysReverts.selector);
        assertEq(returnData, expected);
    }
}
