// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {CounterUUPSV1A16} from "./CounterUUPSV1A16.sol";

/// @title CounterUUPSV2A16 — Assignment 16, V2 implementation
/// @notice Inherits V1 so the storage layout is identical by construction
///         (value slot 0, owner slot 1, __gap after). V2 adds new functions
///         only — no new state variables — so the value set through the
///         proxy under V1 is read back unchanged after the upgrade.
contract CounterUUPSV2A16 is CounterUUPSV1A16 {
    event IncrementedBy(uint256 amount, uint256 newValue);
    event Doubled(uint256 newValue);

    /// @notice New in V2: increment by an arbitrary amount.
    function incrementBy(uint256 amount) external {
        value += amount;
        emit IncrementedBy(amount, value);
    }

    /// @notice New in V2: double the stored value.
    function doubleValue() external {
        value *= 2;
        emit Doubled(value);
    }

    function version() external pure override returns (uint256) {
        return 2;
    }
}
