// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {A19EngineV1} from "./A19EngineV1.sol";

/// @title A19EngineV2
/// @notice UUPS upgrade of A19EngineV1 introducing a flat $1 minting fee.
/// Inherits V1 unchanged (identical storage layout, no new state variables)
/// and overrides only `mintFee()` and `version()`.
/// Fee mechanism: on mint(amount), amount must exceed the fee; the borrower
/// receives amount - 1e18, the treasury receives 1e18 (exactly $1 of
/// stablecoin), and the borrower's debt increases by the full `amount`.
contract A19EngineV2 is A19EngineV1 {
    uint256 public constant MINT_FEE = 1e18; // flat $1, in stablecoin units

    function mintFee() public pure override returns (uint256) {
        return MINT_FEE;
    }

    function version() public pure override returns (uint256) {
        return 2;
    }
}
