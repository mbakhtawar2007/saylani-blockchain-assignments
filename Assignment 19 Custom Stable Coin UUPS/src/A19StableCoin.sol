// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

/// @title A19StableCoin
/// @notice Dollar-targeting stablecoin for Assignment 19. Ownership is
/// transferred to the engine *proxy* address, so mint/burn permission
/// survives the V1 -> V2 UUPS upgrade unchanged.
contract A19StableCoin is ERC20, Ownable {
    error A19StableCoin__NotZeroAddress();
    error A19StableCoin__AmountMustBeMoreThanZero();

    constructor() ERC20("A19 StableCoin", "A19USD") Ownable(msg.sender) {}

    function mint(address to, uint256 amount) external onlyOwner returns (bool) {
        if (to == address(0)) revert A19StableCoin__NotZeroAddress();
        if (amount == 0) revert A19StableCoin__AmountMustBeMoreThanZero();
        _mint(to, amount);
        return true;
    }

    /// @notice Burns stablecoins held by the caller (the engine proxy).
    function burn(uint256 amount) external onlyOwner {
        if (amount == 0) revert A19StableCoin__AmountMustBeMoreThanZero();
        _burn(msg.sender, amount);
    }
}
