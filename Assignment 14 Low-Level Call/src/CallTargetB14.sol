// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

/// @title CallTargetB14 — Assignment 14, contract "B" (the callee)
/// @notice Deliberately simple storage layout so tests can inspect raw slots:
///         slot 0 = storedValue, slot 1 = lastCaller, slot 2 = updateCount.
contract CallTargetB14 {
    uint256 public storedValue; // slot 0
    address public lastCaller; // slot 1
    uint256 public updateCount; // slot 2

    error AlwaysReverts(uint256 attemptedValue);

    event ValueSet(uint256 newValue, address indexed caller);

    /// @notice Updates B's own storage and returns the new value.
    /// @dev When reached via A14's low-level call(), msg.sender here is A14,
    ///      not the externally owned account that called A14.
    function setValue(uint256 newValue) external returns (uint256) {
        storedValue = newValue;
        lastCaller = msg.sender;
        updateCount += 1;
        emit ValueSet(newValue, msg.sender);
        return newValue;
    }

    /// @notice Always reverts, to demonstrate that call() reports failure
    ///         through its success flag instead of bubbling the revert up.
    function setValueOrRevert(uint256 attemptedValue) external pure returns (uint256) {
        revert AlwaysReverts(attemptedValue);
    }
}
