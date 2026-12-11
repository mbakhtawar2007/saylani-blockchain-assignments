// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Test} from "forge-std/Test.sol";
import {CallerA14} from "../../src/assignment14/CallerA14.sol";
import {CallTargetB14} from "../../src/assignment14/CallTargetB14.sol";

contract Assignment14CallTest is Test {
    CallerA14 internal a;
    CallTargetB14 internal b;
    address internal user = makeAddr("user");

    function setUp() public {
        a = new CallerA14();
        b = new CallTargetB14();
    }

    /// Successful call(): B's storage is updated and A decodes the return value.
    function test_CallUpdatesBAndReturnsValue() public {
        vm.prank(user);
        (bool success, uint256 returned) = a.callSetValue(address(b), 42);

        assertTrue(success, "call should succeed");
        assertEq(returned, 42, "A should abi.decode B's returned uint256");
        assertEq(b.storedValue(), 42, "B's storedValue should be updated");
        assertEq(b.updateCount(), 1);
        assertTrue(a.lastCallSuccess());
    }

    /// Inside B, msg.sender is contract A — not the user who called A.
    function test_MsgSenderInsideBIsA() public {
        vm.prank(user);
        a.callSetValue(address(b), 7);

        assertEq(b.lastCaller(), address(a), "B should see A as msg.sender");
        assertTrue(b.lastCaller() != user, "B should NOT see the original user");
    }

    /// Storage-slot inspection: the update landed in B's slots 0/1/2.
    function test_StorageSlotsInB() public {
        vm.prank(user);
        a.callSetValue(address(b), 1234);

        bytes32 slot0 = vm.load(address(b), bytes32(uint256(0)));
        bytes32 slot1 = vm.load(address(b), bytes32(uint256(1)));
        bytes32 slot2 = vm.load(address(b), bytes32(uint256(2)));

        assertEq(uint256(slot0), 1234, "slot 0 = storedValue");
        assertEq(address(uint160(uint256(slot1))), address(a), "slot 1 = lastCaller (A)");
        assertEq(uint256(slot2), 1, "slot 2 = updateCount");
    }

    /// A reverting callee: call() returns success=false, A handles it without
    /// reverting, and B's storage is untouched.
    function test_RevertingCallReturnsFalseAndAHandlesIt() public {
        // Seed B with a known value first.
        a.callSetValue(address(b), 99);

        vm.prank(user);
        (bool success, bytes memory returnData) = a.callRevertingFunction(address(b), 555);

        assertFalse(success, "call to reverting function must report false");
        assertFalse(a.lastCallSuccess());
        assertEq(b.storedValue(), 99, "B's value must be unchanged after the failed call");
        assertEq(b.updateCount(), 1, "failed call must not count as an update");

        // The return data carries B's custom error selector + argument.
        bytes memory expected = abi.encodeWithSelector(CallTargetB14.AlwaysReverts.selector, 555);
        assertEq(returnData, expected, "A should receive B's revert data");
    }

    /// Generic callFunction with hand-encoded calldata reaches the same result.
    function test_GenericCallFunction() public {
        bytes memory data = abi.encodeWithSignature("setValue(uint256)", 2026);
        (bool success, bytes memory returnData) = a.callFunction(address(b), data);

        assertTrue(success);
        assertEq(abi.decode(returnData, (uint256)), 2026);
        assertEq(b.storedValue(), 2026);
        assertEq(b.lastCaller(), address(a));
    }
}
