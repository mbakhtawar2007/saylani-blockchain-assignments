// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Test} from "forge-std/Test.sol";
import {PaymentVerifier712} from "../../src/assignment12/PaymentVerifier712.sol";

contract PaymentVerifier712Test is Test {
    PaymentVerifier712 internal verifier;

    // Known TEST private key (never use for real funds).
    uint256 internal constant SIGNER_KEY = 0xB0B;
    address internal signer;
    address internal recipient = makeAddr("recipient");
    uint256 internal constant AMOUNT = 100e18;

    function setUp() public {
        verifier = new PaymentVerifier712();
        signer = vm.addr(SIGNER_KEY);
    }

    function _sign(address to, uint256 amount) internal view returns (bytes memory) {
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(SIGNER_KEY, verifier.hashPayment(to, amount));
        return abi.encodePacked(r, s, v);
    }

    function test_ValidTypedSignatureVerifies() public view {
        bytes memory signature = _sign(recipient, AMOUNT);
        assertEq(verifier.recoverPaymentSigner(recipient, AMOUNT, signature), signer);
        assertTrue(verifier.verify(signer, recipient, AMOUNT, signature));
    }

    function test_WrongAmountFails() public view {
        bytes memory signature = _sign(recipient, AMOUNT);
        assertFalse(verifier.verify(signer, recipient, AMOUNT + 1, signature));
    }

    function test_WrongRecipientFails() public {
        bytes memory signature = _sign(recipient, AMOUNT);
        assertFalse(verifier.verify(signer, makeAddr("attacker"), AMOUNT, signature));
    }

    function test_SignatureBoundToVerifyingContract() public {
        bytes memory signature = _sign(recipient, AMOUNT);
        PaymentVerifier712 other = new PaymentVerifier712();
        // Same name/version/chain, different verifyingContract => different domain.
        assertTrue(other.domainSeparator() != verifier.domainSeparator());
        assertFalse(other.verify(signer, recipient, AMOUNT, signature));
    }

    function test_SignatureBoundToChain() public {
        bytes memory signature = _sign(recipient, AMOUNT);
        assertTrue(verifier.verify(signer, recipient, AMOUNT, signature));

        vm.chainId(1); // domain separator now commits to a different chainId
        assertFalse(verifier.verify(signer, recipient, AMOUNT, signature));
    }
}
