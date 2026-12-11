// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {EIP712} from "@openzeppelin/contracts/utils/cryptography/EIP712.sol";
import {ECDSA} from "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";

/// @title AuthorizationToken13 — Assignment 13 (EIP-3009).
/// @notice An ERC-20 (6 decimals, like USDC) supporting EIP-3009
///         `transferWithAuthorization`: the token holder signs an EIP-712
///         authorization (recipient, amount, validity window, unique nonce)
///         off-chain, and a second wallet (relayer) submits it on-chain and
///         pays the gas. Each nonce can be used only once, and the
///         authorization is only valid inside its time window.
/// @dev `mint` is permissionless because this is a test/assignment token.
contract AuthorizationToken13 is ERC20, EIP712 {
    bytes32 public constant TRANSFER_WITH_AUTHORIZATION_TYPEHASH = keccak256(
        "TransferWithAuthorization(address from,address to,uint256 value,uint256 validAfter,uint256 validBefore,bytes32 nonce)"
    );
    bytes32 public constant RECEIVE_WITH_AUTHORIZATION_TYPEHASH = keccak256(
        "ReceiveWithAuthorization(address from,address to,uint256 value,uint256 validAfter,uint256 validBefore,bytes32 nonce)"
    );
    bytes32 public constant CANCEL_AUTHORIZATION_TYPEHASH =
        keccak256("CancelAuthorization(address authorizer,bytes32 nonce)");

    /// @notice authorizer => nonce => used/cancelled. This is what makes an
    ///         authorization single-use.
    mapping(address authorizer => mapping(bytes32 nonce => bool)) public authorizationState;

    event AuthorizationUsed(address indexed authorizer, bytes32 indexed nonce);
    event AuthorizationCanceled(address indexed authorizer, bytes32 indexed nonce);

    error Authorization13__AuthorizationAlreadyUsed();
    error Authorization13__AuthorizationNotYetValid();
    error Authorization13__AuthorizationExpired();
    error Authorization13__InvalidSignature();
    error Authorization13__CallerMustBePayee();

    constructor() ERC20("Authorization Token (test)", "AUTH") EIP712("Authorization Token (test)", "1") {}

    function decimals() public pure override returns (uint8) {
        return 6;
    }

    function mint(address to, uint256 amount) external {
        _mint(to, amount);
    }

    function domainSeparator() external view returns (bytes32) {
        return _domainSeparatorV4();
    }

    /// @notice EIP-712 digest the holder signs for a transfer authorization.
    function hashTransferAuthorization(
        address from,
        address to,
        uint256 value,
        uint256 validAfter,
        uint256 validBefore,
        bytes32 nonce
    ) public view returns (bytes32) {
        return _hashTypedDataV4(
            keccak256(abi.encode(TRANSFER_WITH_AUTHORIZATION_TYPEHASH, from, to, value, validAfter, validBefore, nonce))
        );
    }

    /// @notice EIP-712 digest for a receive authorization (payee submits).
    function hashReceiveAuthorization(
        address from,
        address to,
        uint256 value,
        uint256 validAfter,
        uint256 validBefore,
        bytes32 nonce
    ) public view returns (bytes32) {
        return _hashTypedDataV4(
            keccak256(abi.encode(RECEIVE_WITH_AUTHORIZATION_TYPEHASH, from, to, value, validAfter, validBefore, nonce))
        );
    }

    /// @notice EIP-3009: anyone (the relayer) may submit the holder's signed
    ///         authorization and pays the gas; tokens move `from` -> `to`.
    function transferWithAuthorization(
        address from,
        address to,
        uint256 value,
        uint256 validAfter,
        uint256 validBefore,
        bytes32 nonce,
        uint8 v,
        bytes32 r,
        bytes32 s
    ) external {
        _requireValidWindow(validAfter, validBefore);
        _requireUnusedNonce(from, nonce);
        bytes32 digest = hashTransferAuthorization(from, to, value, validAfter, validBefore, nonce);
        _requireSigner(digest, from, v, r, s);
        authorizationState[from][nonce] = true;
        emit AuthorizationUsed(from, nonce);
        _transfer(from, to, value);
    }

    /// @notice EIP-3009 receive variant: only the payee (`to`) may submit,
    ///         which prevents a relayer front-running the payment elsewhere.
    function receiveWithAuthorization(
        address from,
        address to,
        uint256 value,
        uint256 validAfter,
        uint256 validBefore,
        bytes32 nonce,
        uint8 v,
        bytes32 r,
        bytes32 s
    ) external {
        if (msg.sender != to) revert Authorization13__CallerMustBePayee();
        _requireValidWindow(validAfter, validBefore);
        _requireUnusedNonce(from, nonce);
        bytes32 digest = hashReceiveAuthorization(from, to, value, validAfter, validBefore, nonce);
        _requireSigner(digest, from, v, r, s);
        authorizationState[from][nonce] = true;
        emit AuthorizationUsed(from, nonce);
        _transfer(from, to, value);
    }

    /// @notice Holder cancels an unused authorization nonce by signing a
    ///         CancelAuthorization message.
    function cancelAuthorization(address authorizer, bytes32 nonce, uint8 v, bytes32 r, bytes32 s) external {
        _requireUnusedNonce(authorizer, nonce);
        bytes32 digest = _hashTypedDataV4(keccak256(abi.encode(CANCEL_AUTHORIZATION_TYPEHASH, authorizer, nonce)));
        _requireSigner(digest, authorizer, v, r, s);
        authorizationState[authorizer][nonce] = true;
        emit AuthorizationCanceled(authorizer, nonce);
    }

    function _requireValidWindow(uint256 validAfter, uint256 validBefore) internal view {
        if (block.timestamp <= validAfter) revert Authorization13__AuthorizationNotYetValid();
        if (block.timestamp >= validBefore) revert Authorization13__AuthorizationExpired();
    }

    function _requireUnusedNonce(address authorizer, bytes32 nonce) internal view {
        if (authorizationState[authorizer][nonce]) revert Authorization13__AuthorizationAlreadyUsed();
    }

    function _requireSigner(bytes32 digest, address expected, uint8 v, bytes32 r, bytes32 s) internal pure {
        (address recovered, ECDSA.RecoverError err,) = ECDSA.tryRecover(digest, v, r, s);
        if (err != ECDSA.RecoverError.NoError || recovered != expected) {
            revert Authorization13__InvalidSignature();
        }
    }
}
