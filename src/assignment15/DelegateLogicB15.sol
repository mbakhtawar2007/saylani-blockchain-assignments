// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

/// @title DelegateLogicB15 — Assignment 15, contract "B" (the logic contract)
/// @notice Storage layout (MUST match the first slots of DelegateCallerA15):
///         slot 0 = number, slot 1 = lastSender, slot 2 = contextAddress.
///         When A15 delegatecalls into this code, these variable names refer
///         to A's storage slots, msg.sender stays the original caller, and
///         address(this) is A15.
contract DelegateLogicB15 {
    uint256 public number; // slot 0
    address public lastSender; // slot 1
    address public contextAddress; // slot 2

    error LogicAlwaysReverts();

    event NumberSet(uint256 newNumber, address indexed sender, address indexed context);

    constructor() {
        // B's own starting value, so tests can prove B is untouched when its
        // code is executed through delegatecall from A.
        number = 111;
    }

    function setNumber(uint256 newNumber) external returns (uint256) {
        number = newNumber;
        lastSender = msg.sender;
        contextAddress = address(this);
        emit NumberSet(newNumber, msg.sender, address(this));
        return newNumber;
    }

    function setNumberOrRevert() external pure {
        revert LogicAlwaysReverts();
    }
}
