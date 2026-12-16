// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Initializable} from "@openzeppelin/contracts/proxy/utils/Initializable.sol";
import {UUPSUpgradeable} from "@openzeppelin/contracts/proxy/utils/UUPSUpgradeable.sol";

/// @title CounterUUPSV1A16 — Assignment 16, V1 implementation behind a UUPS proxy
/// @notice Deployed behind OpenZeppelin's ERC1967Proxy. All state (value,
///         owner) lives in the PROXY's storage; this implementation contract
///         only supplies code. The proxy delegatecalls into it, so upgrading
///         swaps the code while the proxy address and storage stay put.
///
/// @dev Storage layout (in the proxy): slot 0 = value, slot 1 = owner,
///      slots 2..49 = __gap (reserved so future versions can add variables
///      without shifting anything). Initializable keeps its own state in an
///      ERC-7201 namespaced slot and UUPSUpgradeable holds only an immutable,
///      so neither consumes a sequential slot here.
///      Note: this repo vendors openzeppelin-contracts v5.1.0, which does not
///      include OwnableUpgradeable (that lives in the separate
///      openzeppelin-contracts-upgradeable repo), so ownership is a plain
///      `owner` variable set in initialize() and checked in
///      _authorizeUpgrade — the same pattern OwnableUpgradeable wraps.
contract CounterUUPSV1A16 is Initializable, UUPSUpgradeable {
    uint256 public value; // slot 0
    address public owner; // slot 1

    uint256[48] private __gap; // slots 2..49 reserved for future variables

    error NotOwner(address caller);
    error ZeroOwner();

    event ValueSet(uint256 newValue);
    event Incremented(uint256 newValue);

    /// @dev Disables initialize() on the implementation contract itself, so
    ///      nobody can take over the bare implementation. Initialization must
    ///      happen through the proxy (atomically, in its constructor data).
    constructor() {
        _disableInitializers();
    }

    function initialize(uint256 initialValue, address owner_) external initializer {
        if (owner_ == address(0)) revert ZeroOwner();
        value = initialValue;
        owner = owner_;
    }

    function setValue(uint256 newValue) external {
        value = newValue;
        emit ValueSet(newValue);
    }

    function increment() external {
        value += 1;
        emit Incremented(value);
    }

    function version() external pure virtual returns (uint256) {
        return 1;
    }

    /// @dev UUPS hook: only the owner recorded in proxy storage may upgrade.
    function _authorizeUpgrade(address newImplementation) internal view override {
        if (msg.sender != owner) revert NotOwner(msg.sender);
        // newImplementation is validated by UUPSUpgradeable itself
        // (proxiableUUID check) after this hook returns.
        newImplementation;
    }
}
