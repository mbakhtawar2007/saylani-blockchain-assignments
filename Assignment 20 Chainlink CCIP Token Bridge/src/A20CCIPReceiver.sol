// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {A20Client, IA20Any2EVMMessageReceiver} from "./interfaces/A20CCIPInterfaces.sol";
import {A20BridgeToken} from "./A20BridgeToken.sol";

/// @title A20CCIPReceiver
/// @notice Destination-chain receiver. Only the router may call ccipReceive.
/// In production CCIP the destination token pool mints/releases tokens to
/// this contract before ccipReceive runs; in this local simulation the
/// receiver itself mints the matching amount straight to the recipient
/// encoded in the message data. Each messageId can be processed once.
contract A20CCIPReceiver is IA20Any2EVMMessageReceiver {
    error A20Receiver__OnlyRouter();
    error A20Receiver__AlreadyProcessed(bytes32 messageId);
    error A20Receiver__UnexpectedToken(address token);
    error A20Receiver__NoTokenAmount();

    address public immutable router;
    A20BridgeToken public immutable destToken;

    struct ReceivedRecord {
        address recipient;
        uint256 amount;
        uint64 sourceChainSelector;
    }

    mapping(bytes32 messageId => bool processed) public processedMessages;
    mapping(bytes32 messageId => ReceivedRecord) public receivedMessages;

    event MessageReceived(
        bytes32 indexed messageId, uint64 indexed sourceChainSelector, address indexed recipient, uint256 amount
    );

    constructor(address _router, address _destToken) {
        router = _router;
        destToken = A20BridgeToken(_destToken);
    }

    function ccipReceive(A20Client.Any2EVMMessage calldata message) external override {
        if (msg.sender != router) revert A20Receiver__OnlyRouter();
        if (processedMessages[message.messageId]) revert A20Receiver__AlreadyProcessed(message.messageId);
        if (message.destTokenAmounts.length == 0) revert A20Receiver__NoTokenAmount();
        if (message.destTokenAmounts[0].token != address(destToken)) {
            revert A20Receiver__UnexpectedToken(message.destTokenAmounts[0].token);
        }
        address recipient = abi.decode(message.data, (address));
        uint256 amount = message.destTokenAmounts[0].amount;

        processedMessages[message.messageId] = true;
        receivedMessages[message.messageId] = ReceivedRecord({
            recipient: recipient,
            amount: amount,
            sourceChainSelector: message.sourceChainSelector
        });
        destToken.mint(recipient, amount);
        emit MessageReceived(message.messageId, message.sourceChainSelector, recipient, amount);
    }
}
