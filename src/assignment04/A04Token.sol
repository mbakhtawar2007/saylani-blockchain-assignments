// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";

/// @title Assignment 4 — ERC-20 token
/// @notice A fungible token built on OpenZeppelin's ERC20 implementation.
///         The whole initial supply is minted to the deployer, who can then
///         `transfer` tokens to other wallets. A holder can also `approve`
///         a spender for a limited amount, which the spender then moves
///         with `transferFrom` — never more than the approved allowance.
contract A04Token is ERC20 {
    /// @param name_ Token name, e.g. "Bakhtawar Token".
    /// @param symbol_ Token symbol, e.g. "BKT".
    /// @param initialSupply Whole tokens minted to the deployer
    ///        (scaled by 10 ** decimals, i.e. 18 decimals by default).
    constructor(string memory name_, string memory symbol_, uint256 initialSupply) ERC20(name_, symbol_) {
        _mint(msg.sender, initialSupply * 10 ** decimals());
    }
}
