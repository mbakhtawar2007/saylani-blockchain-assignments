// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {A21BridgeToken} from "./A21BridgeToken.sol";

/// @title A21DestinationBridge
/// @notice Destination-chain side. Only the authorized backend relayer may
/// process a transfer; each transferId is processed exactly once (replay
/// protection via the `processed` mapping). Mints the matching amount.
contract A21DestinationBridge is Ownable {
    error A21Dest__NotRelayer();
    error A21Dest__AlreadyProcessed(bytes32 transferId);
    error A21Dest__ZeroAmount();
    error A21Dest__ZeroAddress();

    A21BridgeToken public immutable token;
    address public relayer;
    mapping(bytes32 transferId => bool processed) public processed;

    event TransferProcessed(bytes32 indexed transferId, address indexed recipient, uint256 amount);
    event RelayerUpdated(address indexed previousRelayer, address indexed newRelayer);

    modifier onlyRelayer() {
        if (msg.sender != relayer) revert A21Dest__NotRelayer();
        _;
    }

    constructor(address _token, address _relayer) Ownable(msg.sender) {
        if (_relayer == address(0)) revert A21Dest__ZeroAddress();
        token = A21BridgeToken(_token);
        relayer = _relayer;
    }

    function setRelayer(address newRelayer) external onlyOwner {
        if (newRelayer == address(0)) revert A21Dest__ZeroAddress();
        emit RelayerUpdated(relayer, newRelayer);
        relayer = newRelayer;
    }

    /// @notice Called by the backend relayer after the source-chain burn is
    /// confirmed. Mints `amount` to `recipient` exactly once per transferId.
    function processTransfer(bytes32 transferId, address recipient, uint256 amount) external onlyRelayer {
        if (amount == 0) revert A21Dest__ZeroAmount();
        if (recipient == address(0)) revert A21Dest__ZeroAddress();
        if (processed[transferId]) revert A21Dest__AlreadyProcessed(transferId);
        processed[transferId] = true;
        token.mint(recipient, amount);
        emit TransferProcessed(transferId, recipient, amount);
    }
}
