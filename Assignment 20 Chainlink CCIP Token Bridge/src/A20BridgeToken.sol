// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

/// @notice Test token used on both simulated chains. Burn-and-mint model:
/// the source router burns, the destination receiver mints (like a CCIP
/// burn/mint token pool).
contract A20BridgeToken is ERC20, Ownable {
    error A20Token__NotMinter();
    error A20Token__NotBurner();

    mapping(address account => bool allowed) public isMinter;
    mapping(address account => bool allowed) public isBurner;

    constructor(string memory name_, string memory symbol_) ERC20(name_, symbol_) Ownable(msg.sender) {}

    function setMinter(address account, bool allowed) external onlyOwner {
        isMinter[account] = allowed;
    }

    function setBurner(address account, bool allowed) external onlyOwner {
        isBurner[account] = allowed;
    }

    function mint(address to, uint256 amount) external {
        if (!isMinter[msg.sender]) revert A20Token__NotMinter();
        _mint(to, amount);
    }

    function burn(address from, uint256 amount) external {
        if (!isBurner[msg.sender]) revert A20Token__NotBurner();
        _burn(from, amount);
    }
}
