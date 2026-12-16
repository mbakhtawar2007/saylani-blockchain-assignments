// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

/// @title MessageVerifier191 — Assignment 11 (EIP-191 signed data).
/// @notice Verifies a plain-text message signed in a wallet
///         (`personal_sign` / `eth_sign` style). The wallet signs the
///         EIP-191 digest `keccak256("\x19Ethereum Signed Message:\n" ||
///         len(message) || message)`; this contract rebuilds that digest and
///         recovers the signer with `ecrecover`. Changing even one word of
///         the message changes the digest, so the same signature no longer
///         recovers the expected signer.
contract MessageVerifier191 {
    error MessageVerifier191__InvalidSignatureLength();
    error MessageVerifier191__InvalidSignature();

    /// @notice Hash of the raw message text.
    function getMessageHash(string memory message) public pure returns (bytes32) {
        return keccak256(bytes(message));
    }

    /// @notice EIP-191 "Ethereum Signed Message" digest of the message —
    ///         exactly what a wallet signs for `personal_sign`.
    function getEthSignedMessageHash(string memory message) public pure returns (bytes32) {
        bytes memory messageBytes = bytes(message);
        return keccak256(
            abi.encodePacked("\x19Ethereum Signed Message:\n", _toString(messageBytes.length), messageBytes)
        );
    }

    /// @notice Recover the signer address from a 65-byte signature over the
    ///         EIP-191 digest of `message`.
    function recoverSigner(string memory message, bytes memory signature) public pure returns (address) {
        bytes32 digest = getEthSignedMessageHash(message);
        (bytes32 r, bytes32 s, uint8 v) = _splitSignature(signature);
        address signer = ecrecover(digest, v, r, s);
        if (signer == address(0)) revert MessageVerifier191__InvalidSignature();
        return signer;
    }

    /// @notice True only if `signature` over `message` was made by
    ///         `expectedSigner`. Any change to the message makes this false.
    function verify(address expectedSigner, string memory message, bytes memory signature)
        external
        pure
        returns (bool)
    {
        return recoverSigner(message, signature) == expectedSigner;
    }

    function _splitSignature(bytes memory signature)
        internal
        pure
        returns (bytes32 r, bytes32 s, uint8 v)
    {
        if (signature.length != 65) revert MessageVerifier191__InvalidSignatureLength();
        assembly {
            r := mload(add(signature, 32))
            s := mload(add(signature, 64))
            v := byte(0, mload(add(signature, 96)))
        }
        // Some signers return v as 0/1 instead of 27/28.
        if (v < 27) v += 27;
    }

    function _toString(uint256 value) internal pure returns (string memory) {
        if (value == 0) return "0";
        uint256 temp = value;
        uint256 digits;
        while (temp != 0) {
            digits++;
            temp /= 10;
        }
        bytes memory buffer = new bytes(digits);
        while (value != 0) {
            digits--;
            buffer[digits] = bytes1(uint8(48 + (value % 10)));
            value /= 10;
        }
        return string(buffer);
    }
}
