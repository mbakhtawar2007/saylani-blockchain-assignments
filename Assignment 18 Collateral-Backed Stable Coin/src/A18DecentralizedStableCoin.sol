// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

/// @title A18DecentralizedStableCoin (DSC)
/// @notice Dollar-targeting stablecoin. Only the owner (the DSCEngine, after
/// ownership is transferred to it) may mint or burn.
contract A18DecentralizedStableCoin is ERC20, Ownable {
    error A18DSC__NotZeroAddress();
    error A18DSC__AmountMustBeMoreThanZero();
    error A18DSC__BurnAmountExceedsBalance();

    constructor() ERC20("DecentralizedStableCoin", "DSC") Ownable(msg.sender) {}

    /// @notice Burn DSC held by the caller (the engine). Engine first pulls DSC in via transferFrom.
    function burn(uint256 _amount) public onlyOwner {
        if (_amount == 0) revert A18DSC__AmountMustBeMoreThanZero();
        if (balanceOf(msg.sender) < _amount) revert A18DSC__BurnAmountExceedsBalance();
        _burn(msg.sender, _amount);
    }

    function mint(address _to, uint256 _amount) external onlyOwner returns (bool) {
        if (_to == address(0)) revert A18DSC__NotZeroAddress();
        if (_amount == 0) revert A18DSC__AmountMustBeMoreThanZero();
        _mint(_to, _amount);
        return true;
    }
}
