// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {EIP712} from "@openzeppelin/contracts/utils/cryptography/EIP712.sol";
import {ECDSA} from "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";

/// @title PaymentVerifier712 — Assignment 12 (EIP-712 typed structured data).
/// @notice A payment message `Payment(address recipient,uint256 amount)` is
///         signed off-chain with an EIP-712 domain that binds the signature
///         to this chain (`chainId`) and this contract (`verifyingContract`),
///         so the same signature cannot be replayed for a different amount,
///         recipient, chain, or contract. Verification happens on-chain.
contract PaymentVerifier712 is EIP712 {
    struct Payment {
        address recipient;
        uint256 amount;
    }

    bytes32 public constant PAYMENT_TYPEHASH = keccak256("Payment(address recipient,uint256 amount)");

    event PaymentVerified(address indexed signer, address indexed recipient, uint256 amount);

    constructor() EIP712("PaymentVerifier12", "1") {}

    /// @notice The EIP-712 domain separator (name, version, chainId,
    ///         verifyingContract) for the current chain.
    function domainSeparator() external view returns (bytes32) {
        return _domainSeparatorV4();
    }

    /// @notice Full EIP-712 digest a wallet signs for this payment:
    ///         `keccak256("\x19\x01" || domainSeparator || structHash)`.
    function hashPayment(address recipient, uint256 amount) public view returns (bytes32) {
        bytes32 structHash = keccak256(abi.encode(PAYMENT_TYPEHASH, recipient, amount));
        return _hashTypedDataV4(structHash);
    }

    /// @notice Recover the signer of a payment signature (address(0) if the
    ///         signature is malformed).
    function recoverPaymentSigner(address recipient, uint256 amount, bytes memory signature)
        public
        view
        returns (address)
    {
        (address recovered, ECDSA.RecoverError err,) = ECDSA.tryRecover(hashPayment(recipient, amount), signature);
        if (err != ECDSA.RecoverError.NoError) return address(0);
        return recovered;
    }

    /// @notice True only if `expectedSigner` signed exactly this recipient
    ///         and amount under this contract's domain on this chain.
    function verify(address expectedSigner, address recipient, uint256 amount, bytes memory signature)
        external
        view
        returns (bool)
    {
        return expectedSigner != address(0) && recoverPaymentSigner(recipient, amount, signature) == expectedSigner;
    }
}
