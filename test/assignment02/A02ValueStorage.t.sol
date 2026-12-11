// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Test} from "forge-std/Test.sol";
import {A02ValueStorage} from "../../src/assignment02/A02ValueStorage.sol";

contract A02ValueStorageTest is Test {
    A02ValueStorage internal store;
    address internal alice = makeAddr("alice");
    address internal bob = makeAddr("bob");

    event ValueChanged(address indexed updater, uint256 oldValue, uint256 newValue);

    function setUp() public {
        store = new A02ValueStorage(42);
    }

    function test_InitialValueIsStored() public view {
        assertEq(store.getValue(), 42);
    }

    function test_UserCanUpdateValue() public {
        vm.prank(alice);
        store.setValue(100);
        assertEq(store.getValue(), 100);
    }

    function test_UpdateEmitsValueChangedEvent() public {
        vm.expectEmit(true, false, false, true, address(store));
        emit ValueChanged(alice, 42, 7);
        vm.prank(alice);
        store.setValue(7);
    }

    function test_SecondUserCanUpdateAgain() public {
        vm.prank(alice);
        store.setValue(100);

        vm.expectEmit(true, false, false, true, address(store));
        emit ValueChanged(bob, 100, 55);
        vm.prank(bob);
        store.setValue(55);

        assertEq(store.getValue(), 55);
    }

    /// Reading state is a view call: it returns the value, changes nothing,
    /// and can be repeated any number of times with the same result.
    function test_ReadingDoesNotChangeState() public {
        assertEq(store.getValue(), 42);
        assertEq(store.getValue(), 42);
        vm.prank(alice);
        store.setValue(9);
        assertEq(store.getValue(), 9);
        assertEq(store.getValue(), 9);
    }

    function testFuzz_SetThenGetReturnsSameValue(uint256 value) public {
        store.setValue(value);
        assertEq(store.getValue(), value);
    }
}
