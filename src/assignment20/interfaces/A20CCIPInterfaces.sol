// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

/// @notice Minimal local copy of Chainlink CCIP's `Client` library shapes
/// (field names/order match the real library) so the sender/receiver code
/// reads the same as production CCIP code without importing Chainlink's repo.
library A20Client {
    struct EVMTokenAmount {
        address token;
        uint256 amount;
    }

    struct EVM2AnyMessage {
        bytes receiver; // abi.encode(destination receiver address)
        bytes data; // arbitrary payload, here abi.encode(recipient)
        EVMTokenAmount[] tokenAmounts;
        address feeToken; // address(0) = pay fee in native gas token
        bytes extraArgs; // e.g. Client._argsToBytes(EVMExtraArgsV1{gasLimit})
    }

    struct Any2EVMMessage {
        bytes32 messageId;
        uint64 sourceChainSelector;
        bytes sender; // abi.encode(source sender address)
        bytes data;
        EVMTokenAmount[] destTokenAmounts;
    }
}

/// @notice Subset of Chainlink's IRouterClient.
interface IA20RouterClient {
    function ccipSend(uint64 destinationChainSelector, A20Client.EVM2AnyMessage calldata message)
        external
        payable
        returns (bytes32 messageId);

    function getFee(uint64 destinationChainSelector, A20Client.EVM2AnyMessage calldata message)
        external
        view
        returns (uint256 fee);

    function isChainSupported(uint64 chainSelector) external view returns (bool supported);
}

/// @notice Subset of Chainlink's IAny2EVMMessageReceiver.
interface IA20Any2EVMMessageReceiver {
    function ccipReceive(A20Client.Any2EVMMessage calldata message) external;
}
