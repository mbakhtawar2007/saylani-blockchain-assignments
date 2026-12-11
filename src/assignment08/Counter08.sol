// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

/// @title Counter08 — Assignment 8 example contract for Foundry build/test/deploy.
/// @notice A deliberately small contract: a successful state-changing call
///         (`increment`) and calls that must revert (`decrement` at zero,
///         `incrementBy(0)`), so Forge tests can cover both paths.
contract Counter08 {
    uint256 public count;

    event CountChanged(uint256 newCount);

    error Counter08__CannotDecrementBelowZero();
    error Counter08__ZeroIncrement();

    constructor(uint256 initialCount) {
        count = initialCount;
    }

    /// @notice Successful call: increases the stored count by one.
    function increment() external {
        count += 1;
        emit CountChanged(count);
    }

    /// @notice Increases the count by `amount`; reverts if `amount` is zero.
    function incrementBy(uint256 amount) external {
        if (amount == 0) revert Counter08__ZeroIncrement();
        count += amount;
        emit CountChanged(count);
    }

    /// @notice Decreases the count by one; reverts when the count is zero.
    function decrement() external {
        if (count == 0) revert Counter08__CannotDecrementBelowZero();
        count -= 1;
        emit CountChanged(count);
    }
}
