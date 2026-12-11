// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {IVRFCoordinatorV2_09, IVRFConsumer09} from "./ChainlinkInterfaces09.sol";

/// @title MockVRFCoordinator09 — MOCK Chainlink VRF coordinator for tests.
/// @notice NOT Chainlink: it produces no verifiable randomness. It records
///         each request and lets a test fulfill it with a chosen word, which
///         is exactly what a unit test needs to check the payout logic. On a
///         testnet the real Chainlink coordinator would be used instead.
contract MockVRFCoordinator09 is IVRFCoordinatorV2_09 {
    uint256 public nextRequestId = 1;
    mapping(uint256 requestId => address consumer) public consumers;
    mapping(uint256 requestId => bool fulfilled) public fulfilled;

    event RandomWordsRequested(uint256 indexed requestId, address indexed consumer);
    event RandomWordsFulfilled(uint256 indexed requestId, uint256 word);

    function requestRandomWords(bytes32, uint256, uint16, uint32, uint32 numWords)
        external
        override
        returns (uint256 requestId)
    {
        require(numWords == 1, "mock supports 1 word");
        requestId = nextRequestId++;
        consumers[requestId] = msg.sender;
        emit RandomWordsRequested(requestId, msg.sender);
    }

    /// @notice Fulfill a pending request with a caller-chosen word (test only).
    function fulfill(uint256 requestId, uint256 word) external {
        address consumer = consumers[requestId];
        require(consumer != address(0), "unknown request");
        require(!fulfilled[requestId], "already fulfilled");
        fulfilled[requestId] = true;
        uint256[] memory words = new uint256[](1);
        words[0] = word;
        emit RandomWordsFulfilled(requestId, word);
        IVRFConsumer09(consumer).rawFulfillRandomWords(requestId, words);
    }
}
