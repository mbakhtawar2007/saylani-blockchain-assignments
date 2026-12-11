// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Test} from "forge-std/Test.sol";
import {Counter08} from "../../src/assignment08/Counter08.sol";

contract Counter08Test is Test {
    Counter08 internal counter;

    function setUp() public {
        counter = new Counter08(0);
    }

    /// Successful call: state changes and the event is emitted.
    function test_IncrementSucceeds() public {
        vm.expectEmit(true, true, true, true);
        emit Counter08.CountChanged(1);
        counter.increment();
        assertEq(counter.count(), 1);

        counter.incrementBy(41);
        assertEq(counter.count(), 42);
    }

    /// Reverting call: decrementing a zero counter must revert.
    function test_DecrementAtZeroReverts() public {
        vm.expectRevert(Counter08.Counter08__CannotDecrementBelowZero.selector);
        counter.decrement();
        assertEq(counter.count(), 0);
    }

    /// Reverting call: a zero increment is rejected.
    function test_IncrementByZeroReverts() public {
        vm.expectRevert(Counter08.Counter08__ZeroIncrement.selector);
        counter.incrementBy(0);
    }

    function test_DecrementAfterIncrement() public {
        counter.increment();
        counter.decrement();
        assertEq(counter.count(), 0);
    }
}
