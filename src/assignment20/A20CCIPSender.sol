// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {A20Client, IA20RouterClient} from "./interfaces/A20CCIPInterfaces.sol";

/// @title A20CCIPSender
/// @notice Source-chain sender, written the way a production CCIP sender is:
/// build an EVM2AnyMessage, quote the fee with router.getFee, approve the
/// router for the tokens, then call router.ccipSend paying the fee in the
/// native token (feeToken = address(0)). Point `router` at the real
/// Chainlink Router for the source chain and this works on a testnet.
contract A20CCIPSender {
    error A20Sender__InsufficientFee(uint256 required, uint256 provided);
    error A20Sender__TransferFailed();
    error A20Sender__RefundFailed();
    error A20Sender__ZeroAddress();
    error A20Sender__ZeroAmount();

    IA20RouterClient public immutable router;
    IERC20 public immutable token;
    uint64 public immutable destinationChainSelector;
    address public immutable destinationReceiver;

    struct SentRecord {
        address recipient;
        uint256 amount;
        uint256 feePaid;
    }

    mapping(bytes32 messageId => SentRecord) public sentMessages;
    bytes32 public lastMessageId;

    event TokensSent(bytes32 indexed messageId, address indexed recipient, uint256 amount, uint256 fee);

    constructor(address _router, address _token, uint64 _destinationChainSelector, address _destinationReceiver) {
        router = IA20RouterClient(_router);
        token = IERC20(_token);
        destinationChainSelector = _destinationChainSelector;
        destinationReceiver = _destinationReceiver;
    }

    function _buildMessage(address recipient, uint256 amount)
        internal
        view
        returns (A20Client.EVM2AnyMessage memory)
    {
        A20Client.EVMTokenAmount[] memory tokenAmounts = new A20Client.EVMTokenAmount[](1);
        tokenAmounts[0] = A20Client.EVMTokenAmount({token: address(token), amount: amount});
        return A20Client.EVM2AnyMessage({
            receiver: abi.encode(destinationReceiver),
            data: abi.encode(recipient),
            tokenAmounts: tokenAmounts,
            feeToken: address(0), // pay fee in native token
            extraArgs: ""
        });
    }

    function quoteFee(address recipient, uint256 amount) external view returns (uint256) {
        return router.getFee(destinationChainSelector, _buildMessage(recipient, amount));
    }

    /// @notice Send `amount` tokens to `recipient` on the destination chain.
    /// Caller must approve this contract for `amount` and send >= fee as msg.value.
    function sendTokens(address recipient, uint256 amount) external payable returns (bytes32 messageId) {
        if (recipient == address(0)) revert A20Sender__ZeroAddress();
        if (amount == 0) revert A20Sender__ZeroAmount();
        A20Client.EVM2AnyMessage memory message = _buildMessage(recipient, amount);
        uint256 fee = router.getFee(destinationChainSelector, message);
        if (msg.value < fee) revert A20Sender__InsufficientFee(fee, msg.value);

        if (!token.transferFrom(msg.sender, address(this), amount)) revert A20Sender__TransferFailed();
        if (!token.approve(address(router), amount)) revert A20Sender__TransferFailed();

        messageId = router.ccipSend{value: fee}(destinationChainSelector, message);

        sentMessages[messageId] = SentRecord({recipient: recipient, amount: amount, feePaid: fee});
        lastMessageId = messageId;
        emit TokensSent(messageId, recipient, amount, fee);

        uint256 excess = msg.value - fee;
        if (excess > 0) {
            (bool refunded,) = msg.sender.call{value: excess}("");
            if (!refunded) revert A20Sender__RefundFailed();
        }
    }
}
