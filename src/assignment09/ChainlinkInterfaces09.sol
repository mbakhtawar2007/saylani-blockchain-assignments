// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

/// @title Minimal Chainlink interfaces for Assignment 9.
/// @notice Signatures match the real Chainlink Automation and VRF v2
///         interfaces so the lottery can be pointed at the real coordinator /
///         Automation registry on a testnet without code changes. Only the
///         functions this assignment uses are declared.

/// @notice Chainlink Automation compatible interface (real signatures).
interface AutomationCompatibleInterface09 {
    function checkUpkeep(bytes calldata checkData) external returns (bool upkeepNeeded, bytes memory performData);
    function performUpkeep(bytes calldata performData) external;
}

/// @notice Chainlink VRF v2 coordinator interface (subset, real signatures).
interface IVRFCoordinatorV2_09 {
    function requestRandomWords(
        bytes32 keyHash,
        uint256 subId,
        uint16 minimumRequestConfirmations,
        uint32 callbackGasLimit,
        uint32 numWords
    ) external returns (uint256 requestId);
}

/// @notice Callback the VRF coordinator invokes on the consumer.
/// @dev In real Chainlink VRF v2 the coordinator calls `rawFulfillRandomWords`
///      on the consumer, which checks `msg.sender` is the coordinator before
///      running the internal fulfillment logic.
interface IVRFConsumer09 {
    function rawFulfillRandomWords(uint256 requestId, uint256[] calldata randomWords) external;
}
