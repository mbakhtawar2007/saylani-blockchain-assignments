// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Test} from "forge-std/Test.sol";
import {MessageVerifier191} from "../../src/assignment11/MessageVerifier191.sol";

contract MessageVerifier191Test is Test {
    MessageVerifier191 internal verifier;

    // Known TEST private key (never use for real funds).
    uint256 internal constant SIGNER_KEY = 0xA11CE;
    address internal signer;

    string internal constant MESSAGE = "I approve this payment";

    function setUp() public {
        verifier = new MessageVerifier191();
        signer = vm.addr(SIGNER_KEY);
    }

    function _sign(string memory message) internal view returns (bytes memory) {
        bytes32 digest = verifier.getEthSignedMessageHash(message);
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(SIGNER_KEY, digest);
        return abi.encodePacked(r, s, v);
    }

    function test_ValidSignatureRecoversSigner() public view {
        bytes memory signature = _sign(MESSAGE);
        assertEq(verifier.recoverSigner(MESSAGE, signature), signer);
        assertTrue(verifier.verify(signer, MESSAGE, signature));
    }

    function test_ChangingOneWordBreaksSignature() public view {
        bytes memory signature = _sign(MESSAGE);
        string memory tampered = "I reject this payment"; // one word changed

        address recovered = verifier.recoverSigner(tampered, signature);
        assertTrue(recovered != signer, "tampered message must not recover the signer");
        assertFalse(verifier.verify(signer, tampered, signature));
    }

    function test_WrongExpectedSignerFails() public {
        bytes memory signature = _sign(MESSAGE);
        assertFalse(verifier.verify(makeAddr("someoneElse"), MESSAGE, signature));
    }

    function test_InvalidSignatureLengthReverts() public {
        vm.expectRevert(MessageVerifier191.MessageVerifier191__InvalidSignatureLength.selector);
        verifier.recoverSigner(MESSAGE, hex"1234");
    }
}
