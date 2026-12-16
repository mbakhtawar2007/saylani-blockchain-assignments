// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {A21BridgeToken} from "./A21BridgeToken.sol";

/// @title A21SourceBridge
/// @notice Source-chain side of the custom bridge. Burns the user's tokens
/// and emits TransferInitiated with a unique transferId. The off-chain
/// backend relayer watches for this event, waits for confirmations, then
/// calls DestinationBridge.processTransfer on the other chain.
contract A21SourceBridge {
    error A21Source__ZeroAmount();
    error A21Source__ZeroAddress();
    error A21Source__TransferFailed();

    A21BridgeToken public immutable token;
    uint256 public nonce;

    struct Transfer {
        address sender;
        address recipient;
        uint256 amount;
        bool exists;
    }

    mapping(bytes32 transferId => Transfer) public transfers;

    event TransferInitiated(
        bytes32 indexed transferId, address indexed sender, address indexed recipient, uint256 amount, uint256 nonce
    );

    constructor(address _token) {
        token = A21BridgeToken(_token);
    }

    /// @notice Burn `amount` of caller's tokens; `recipient` receives the
    /// matching mint on the destination chain. Caller must approve first.
    function initiateTransfer(address recipient, uint256 amount) external returns (bytes32 transferId) {
        if (amount == 0) revert A21Source__ZeroAmount();
        if (recipient == address(0)) revert A21Source__ZeroAddress();

        nonce++;
        transferId = keccak256(abi.encode(address(this), nonce, msg.sender, recipient, amount));
        transfers[transferId] = Transfer({sender: msg.sender, recipient: recipient, amount: amount, exists: true});

        if (!token.transferFrom(msg.sender, address(this), amount)) revert A21Source__TransferFailed();
        token.burn(address(this), amount);

        emit TransferInitiated(transferId, msg.sender, recipient, amount, nonce);
    }
}
