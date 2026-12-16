// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

/// @title Assignment 2 — Solidity programming: stored value with an event
/// @notice Stores a single number. Anyone can update it; every update emits
///         an event. Reading the value is a `view` call (no transaction, no
///         gas when called off-chain), while updating it sends a transaction
///         that permanently changes on-chain state.
contract A02ValueStorage {
    /// @dev The stored value. `private` so reads go through `getValue()`,
    ///      which makes the read-vs-transaction distinction explicit.
    uint256 private s_value;

    /// @notice Emitted whenever the stored value changes.
    /// @param updater The address that sent the update transaction.
    /// @param oldValue The value before the update.
    /// @param newValue The value after the update.
    event ValueChanged(address indexed updater, uint256 oldValue, uint256 newValue);

    /// @param initialValue The value stored at deployment time.
    constructor(uint256 initialValue) {
        s_value = initialValue;
    }

    /// @notice Read the current value. This is a `view` function: calling it
    ///         off-chain (e.g. `eth_call`) costs no gas and changes nothing.
    function getValue() external view returns (uint256) {
        return s_value;
    }

    /// @notice Update the stored value. This is a state-changing function, so
    ///         it must be sent as a signed transaction and costs gas.
    /// @param newValue The new value to store.
    function setValue(uint256 newValue) external {
        uint256 oldValue = s_value;
        s_value = newValue;
        emit ValueChanged(msg.sender, oldValue, newValue);
    }
}
