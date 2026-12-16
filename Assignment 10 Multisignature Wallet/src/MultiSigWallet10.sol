// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

/// @title MultiSigWallet10 — Assignment 10.
/// @notice A 2-of-3 multisignature wallet: exactly three owners, and a
///         payment needs approvals from two distinct owners before it can
///         execute. One approval is insufficient, a non-owner can neither
///         submit nor approve, and an executed payment can never run again.
contract MultiSigWallet10 {
    struct Transaction {
        address to;
        uint256 value;
        bytes data;
        bool executed;
        uint256 approvals;
    }

    uint256 public constant REQUIRED_APPROVALS = 2;

    address[] public owners;
    mapping(address => bool) public isOwner;

    Transaction[] public transactions;
    mapping(uint256 txId => mapping(address owner => bool)) public hasApproved;

    event Deposit(address indexed sender, uint256 amount);
    event TransactionSubmitted(uint256 indexed txId, address indexed to, uint256 value);
    event TransactionApproved(uint256 indexed txId, address indexed owner, uint256 approvals);
    event TransactionExecuted(uint256 indexed txId, address indexed to, uint256 value);

    error MultiSig10__NeedExactlyThreeOwners();
    error MultiSig10__InvalidOwner();
    error MultiSig10__DuplicateOwner();
    error MultiSig10__NotOwner();
    error MultiSig10__TxDoesNotExist();
    error MultiSig10__AlreadyApproved();
    error MultiSig10__AlreadyExecuted();
    error MultiSig10__NotEnoughApprovals(uint256 approvals, uint256 required);
    error MultiSig10__ExecutionFailed();

    modifier onlyOwner() {
        if (!isOwner[msg.sender]) revert MultiSig10__NotOwner();
        _;
    }

    modifier txExists(uint256 txId) {
        if (txId >= transactions.length) revert MultiSig10__TxDoesNotExist();
        _;
    }

    constructor(address[] memory owners_) {
        if (owners_.length != 3) revert MultiSig10__NeedExactlyThreeOwners();
        for (uint256 i = 0; i < owners_.length; i++) {
            address owner = owners_[i];
            if (owner == address(0)) revert MultiSig10__InvalidOwner();
            if (isOwner[owner]) revert MultiSig10__DuplicateOwner();
            isOwner[owner] = true;
            owners.push(owner);
        }
    }

    receive() external payable {
        emit Deposit(msg.sender, msg.value);
    }

    /// @notice An owner proposes a payment. Submitting does not approve it.
    function submitTransaction(address to, uint256 value, bytes calldata data)
        external
        onlyOwner
        returns (uint256 txId)
    {
        txId = transactions.length;
        transactions.push(Transaction({to: to, value: value, data: data, executed: false, approvals: 0}));
        emit TransactionSubmitted(txId, to, value);
    }

    /// @notice An owner approves a pending payment; each owner counts once.
    function approveTransaction(uint256 txId) external onlyOwner txExists(txId) {
        Transaction storage txn = transactions[txId];
        if (txn.executed) revert MultiSig10__AlreadyExecuted();
        if (hasApproved[txId][msg.sender]) revert MultiSig10__AlreadyApproved();
        hasApproved[txId][msg.sender] = true;
        txn.approvals += 1;
        emit TransactionApproved(txId, msg.sender, txn.approvals);
    }

    /// @notice Execute a payment once it has 2 distinct owner approvals.
    /// @dev `executed` is set before the external call, so the same payment
    ///      can never execute twice (including via reentrancy).
    function executeTransaction(uint256 txId) external onlyOwner txExists(txId) {
        Transaction storage txn = transactions[txId];
        if (txn.executed) revert MultiSig10__AlreadyExecuted();
        if (txn.approvals < REQUIRED_APPROVALS) {
            revert MultiSig10__NotEnoughApprovals(txn.approvals, REQUIRED_APPROVALS);
        }
        txn.executed = true;
        (bool success,) = txn.to.call{value: txn.value}(txn.data);
        if (!success) revert MultiSig10__ExecutionFailed();
        emit TransactionExecuted(txId, txn.to, txn.value);
    }

    function getOwners() external view returns (address[] memory) {
        return owners;
    }

    function getTransactionCount() external view returns (uint256) {
        return transactions.length;
    }
}
