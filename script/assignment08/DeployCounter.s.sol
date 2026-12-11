// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Script, console} from "forge-std/Script.sol";
import {Counter08} from "../../src/assignment08/Counter08.sol";

/// @title DeployCounter08 — Assignment 8 deployment script.
/// @notice Env-driven so the same script runs against local Anvil and a
///         testnet; only the RPC URL / private key change:
///           PRIVATE_KEY   (required) deployer key — a local Anvil test key
///                         locally, a testnet-only key on a testnet. Never
///                         commit a real key.
///           INITIAL_COUNT (optional) starting count, defaults to 0.
contract DeployCounter08 is Script {
    function run() external returns (Counter08 counter) {
        uint256 deployerKey = vm.envUint("PRIVATE_KEY");
        uint256 initialCount = vm.envOr("INITIAL_COUNT", uint256(0));

        vm.startBroadcast(deployerKey);
        counter = new Counter08(initialCount);
        vm.stopBroadcast();

        console.log("Counter08 deployed at:", address(counter));
        console.log("Initial count:", counter.count());
    }
}
