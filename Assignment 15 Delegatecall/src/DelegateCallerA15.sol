// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {DelegateLogicB15} from "./DelegateLogicB15.sol";

/// @title DelegateCallerA15 — Assignment 15, contract "A" (the caller)
/// @notice Runs B15's code with delegatecall(). The first three storage slots
///         intentionally mirror DelegateLogicB15 exactly; if the layouts did
///         not match, B's writes would land in the wrong slots of A.
///         slot 0 = number, slot 1 = lastSender, slot 2 = contextAddress,
///         slot 3 = logic (A-only, after the shared layout).
contract DelegateCallerA15 {
    uint256 public number; // slot 0 — same position as B15.number
    address public lastSender; // slot 1 — same position as B15.lastSender
    address public contextAddress; // slot 2 — same position as B15.contextAddress
    address public logic; // slot 3 — A-only

    event DelegateCallSucceeded(address indexed logic, bytes returnData);
    event DelegateCallFailed(address indexed logic, bytes returnData);

    constructor(address logic_) {
        logic = logic_;
    }

    /// @notice delegatecall B15.setNumber(newNumber): B's code, A's storage,
    ///         original caller's msg.sender. Returns the decoded value.
    function delegateSetNumber(uint256 newNumber) external returns (bool success, uint256 returnedValue) {
        bytes memory data = abi.encodeCall(DelegateLogicB15.setNumber, (newNumber));
        bytes memory returnData;
        (success, returnData) = logic.delegatecall(data);
        if (success && returnData.length >= 32) {
            returnedValue = abi.decode(returnData, (uint256));
            emit DelegateCallSucceeded(logic, returnData);
        } else {
            success = false;
            emit DelegateCallFailed(logic, returnData);
        }
    }

    /// @notice delegatecall into a reverting function: like call(), the
    ///         failure is reported via the success flag, not by reverting A.
    function delegateRevertingFunction() external returns (bool success, bytes memory returnData) {
        bytes memory data = abi.encodeCall(DelegateLogicB15.setNumberOrRevert, ());
        (success, returnData) = logic.delegatecall(data);
        if (success) {
            emit DelegateCallSucceeded(logic, returnData);
        } else {
            emit DelegateCallFailed(logic, returnData);
        }
    }
}
