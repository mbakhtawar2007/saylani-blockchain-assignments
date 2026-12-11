// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";

/// @title MockUSDC09 — MOCK test USDC for Assignment 9 (not real USDC).
/// @notice 6 decimals like real USDC. `mint` is permissionless because this
///         is a test token only; never deploy this as a real asset.
contract MockUSDC09 is ERC20 {
    constructor() ERC20("Mock USD Coin (test)", "mUSDC") {}

    function decimals() public pure override returns (uint8) {
        return 6;
    }

    function mint(address to, uint256 amount) external {
        _mint(to, amount);
    }
}
