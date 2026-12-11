// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {CallTargetB14} from "./CallTargetB14.sol";

/// @title CallerA14 — Assignment 14, contract "A" (the caller)
/// @notice Calls contract B with the low-level `call()` primitive, checks the
///         success flag, and abi.decodes the returned data. A revert inside B
///         does NOT revert A: call() returns `success == false` plus the
///         revert data, and A decides how to handle it.
contract CallerA14 {
    bool public lastCallSuccess;
    bytes public lastReturnData;

    event CallSucceeded(address indexed target, bytes returnData);
    event CallFailed(address indexed target, bytes returnData);

    /// @notice Generic low-level call with pre-encoded calldata.
    /// @return success The flag returned by call().
    /// @return returnData Raw bytes returned (or revert data) from the target.
    function callFunction(address target, bytes calldata data)
        external
        returns (bool success, bytes memory returnData)
    {
        (success, returnData) = target.call(data);
        lastCallSuccess = success;
        lastReturnData = returnData;
        if (success) {
            emit CallSucceeded(target, returnData);
        } else {
            emit CallFailed(target, returnData);
        }
    }

    /// @notice Calls B.setValue(newValue) via call() and decodes the uint256
    ///         B returns. On failure returns (false, 0) instead of reverting.
    function callSetValue(address target, uint256 newValue)
        external
        returns (bool success, uint256 returnedValue)
    {
        bytes memory data = abi.encodeCall(CallTargetB14.setValue, (newValue));
        bytes memory returnData;
        (success, returnData) = target.call(data);
        lastCallSuccess = success;
        lastReturnData = returnData;
        if (success && returnData.length >= 32) {
            returnedValue = abi.decode(returnData, (uint256));
            emit CallSucceeded(target, returnData);
        } else {
            // Failure (or an empty reply, e.g. calling an EOA): handled here,
            // A's transaction itself still succeeds.
            success = success && returnData.length >= 32;
            emit CallFailed(target, returnData);
        }
    }

    /// @notice Calls B.setValueOrRevert(value) via call(). B always reverts,
    ///         so this demonstrates the success == false path: A records the
    ///         failure and the revert data, and does not itself revert.
    function callRevertingFunction(address target, uint256 value)
        external
        returns (bool success, bytes memory returnData)
    {
        bytes memory data = abi.encodeCall(CallTargetB14.setValueOrRevert, (value));
        (success, returnData) = target.call(data);
        lastCallSuccess = success;
        lastReturnData = returnData;
        if (success) {
            emit CallSucceeded(target, returnData);
        } else {
            emit CallFailed(target, returnData);
        }
    }
}
