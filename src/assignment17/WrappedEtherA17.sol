// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";

/// @title WrappedEtherA17 — Assignment 17, Wrapped Ethereum (WETH)
/// @notice ETH is not an ERC-20, so DeFi contracts cannot handle it through
///         the standard token interface. WETH wraps it 1:1: deposit ETH and
///         receive the same amount of ERC-20 WETH; burn WETH to unwrap the
///         same amount of ETH back. Every WETH in existence is backed by
///         exactly 1 wei of ETH held by this contract.
contract WrappedEtherA17 is ERC20 {
    error ZeroDeposit();
    error EthTransferFailed(address to, uint256 amount);

    event Deposit(address indexed account, uint256 amount);
    event Withdrawal(address indexed account, uint256 amount);

    constructor() ERC20("Wrapped Ether", "WETH") {}

    /// @notice Deposit ETH, mint the same amount of WETH to the sender.
    function deposit() public payable {
        if (msg.value == 0) revert ZeroDeposit();
        _mint(msg.sender, msg.value);
        emit Deposit(msg.sender, msg.value);
    }

    /// @notice Burn `amount` WETH and send the same amount of ETH back.
    /// @dev Checks-effects-interactions: the burn happens before the ETH
    ///      transfer, so a reentrant receiver cannot withdraw twice.
    ///      Over-withdrawing reverts inside ERC20._burn
    ///      (ERC20InsufficientBalance).
    function withdraw(uint256 amount) external {
        _burn(msg.sender, amount);
        emit Withdrawal(msg.sender, amount);
        (bool success,) = msg.sender.call{value: amount}("");
        if (!success) revert EthTransferFailed(msg.sender, amount);
    }

    /// @notice Plain ETH transfers to the contract are treated as deposits,
    ///         minting WETH to the sender (canonical WETH behaviour).
    receive() external payable {
        deposit();
    }
}
