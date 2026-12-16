// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {A20Client, IA20RouterClient, IA20Any2EVMMessageReceiver} from "./interfaces/A20CCIPInterfaces.sol";
import {A20BridgeToken} from "./A20BridgeToken.sol";

/// @title A20MockCCIPRouter
/// @notice LOCAL STAND-IN for Chainlink's CCIP network. On a real network the
/// Router contract on the source chain emits an event, Chainlink's DON
/// (Decentralized Oracle Network) observes it, and the Router on the
/// destination chain calls `ccipReceive` on the receiver — asynchronously,
/// minutes later. This mock collapses both routers + the DON into one
/// contract that delivers synchronously in the same transaction, so the
/// full flow can be tested locally. It burns the source tokens (burn/mint
/// token-pool model) and the destination receiver mints the matching amount.
contract A20MockCCIPRouter is IA20RouterClient, Ownable {
    error A20Router__UnsupportedChain(uint64 chainSelector);
    error A20Router__InsufficientFee(uint256 required, uint256 provided);
    error A20Router__NoTokenAmount();
    error A20Router__TransferFailed();

    uint256 public constant MOCK_FEE = 0.001 ether; // flat native-token fee
    uint64 public immutable sourceChainSelector;

    struct Destination {
        address receiver;
        address destToken;
    }

    struct MessageRecord {
        address sender;
        uint64 destinationChainSelector;
        address recipient;
        uint256 amount;
        bool delivered;
    }

    mapping(uint64 chainSelector => Destination) public destinations;
    mapping(bytes32 messageId => MessageRecord) public messages;
    uint256 public nonce;

    event DestinationConfigured(uint64 indexed chainSelector, address receiver, address destToken);
    event CCIPMessageSent(
        bytes32 indexed messageId,
        uint64 indexed destinationChainSelector,
        address indexed sender,
        address recipient,
        uint256 amount
    );
    event CCIPMessageDelivered(bytes32 indexed messageId);

    constructor(uint64 _sourceChainSelector) Ownable(msg.sender) {
        sourceChainSelector = _sourceChainSelector;
    }

    function setDestination(uint64 chainSelector, address receiver, address destToken) external onlyOwner {
        destinations[chainSelector] = Destination({receiver: receiver, destToken: destToken});
        emit DestinationConfigured(chainSelector, receiver, destToken);
    }

    function isChainSupported(uint64 chainSelector) external view override returns (bool) {
        return destinations[chainSelector].receiver != address(0);
    }

    function getFee(uint64 destinationChainSelector, A20Client.EVM2AnyMessage calldata)
        external
        view
        override
        returns (uint256)
    {
        if (destinations[destinationChainSelector].receiver == address(0)) {
            revert A20Router__UnsupportedChain(destinationChainSelector);
        }
        return MOCK_FEE;
    }

    function ccipSend(uint64 destinationChainSelector, A20Client.EVM2AnyMessage calldata message)
        external
        payable
        override
        returns (bytes32 messageId)
    {
        Destination memory dest = destinations[destinationChainSelector];
        if (dest.receiver == address(0)) revert A20Router__UnsupportedChain(destinationChainSelector);
        if (msg.value < MOCK_FEE) revert A20Router__InsufficientFee(MOCK_FEE, msg.value);
        if (message.tokenAmounts.length == 0) revert A20Router__NoTokenAmount();

        A20Client.EVMTokenAmount calldata tokenAmount = message.tokenAmounts[0];
        address recipient = abi.decode(message.data, (address));

        // Pull tokens from the sender contract and burn them (source side).
        if (!IERC20(tokenAmount.token).transferFrom(msg.sender, address(this), tokenAmount.amount)) {
            revert A20Router__TransferFailed();
        }
        A20BridgeToken(tokenAmount.token).burn(address(this), tokenAmount.amount);

        nonce++;
        messageId = keccak256(
            abi.encode(address(this), nonce, msg.sender, destinationChainSelector, recipient, tokenAmount.amount)
        );
        messages[messageId] = MessageRecord({
            sender: msg.sender,
            destinationChainSelector: destinationChainSelector,
            recipient: recipient,
            amount: tokenAmount.amount,
            delivered: false
        });
        emit CCIPMessageSent(messageId, destinationChainSelector, msg.sender, recipient, tokenAmount.amount);

        // Deliver to the destination receiver (the DON's job on a real network).
        A20Client.EVMTokenAmount[] memory destTokenAmounts = new A20Client.EVMTokenAmount[](1);
        destTokenAmounts[0] = A20Client.EVMTokenAmount({token: dest.destToken, amount: tokenAmount.amount});
        A20Client.Any2EVMMessage memory any2EvmMessage = A20Client.Any2EVMMessage({
            messageId: messageId,
            sourceChainSelector: sourceChainSelector,
            sender: abi.encode(msg.sender),
            data: message.data,
            destTokenAmounts: destTokenAmounts
        });
        IA20Any2EVMMessageReceiver(dest.receiver).ccipReceive(any2EvmMessage);

        messages[messageId].delivered = true;
        emit CCIPMessageDelivered(messageId);
    }
}
