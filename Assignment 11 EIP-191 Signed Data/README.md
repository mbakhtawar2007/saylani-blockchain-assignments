# Assignment 11: EIP-191 Signed Data

**Student:** Muhammad Bakhtawar  
**Course:** Saylani Tech Bootcamps — Blockchain 8.0  
**Assignment list prepared by:** Muhammad Sameer

# Assignment 11 — EIP-191 signed data

## Objective

Sign a plain-text message in a wallet. Verify the signature in a contract
by recovering the signer's address, then change one word and check whether
the signature still matches the expected signer.

## Design

A wallet's `personal_sign` signs the EIP-191 digest
`keccak256("\x19Ethereum Signed Message:\n" || len(message) || message)`.
`MessageVerifier191` rebuilds that digest on-chain
(`getEthSignedMessageHash`), splits the 65-byte signature into `r`, `s`,
`v`, and recovers the signer with `ecrecover`. `verify(expectedSigner,
message, signature)` is true only when the recovered address matches.
Because the digest commits to the exact message text, changing one word
produces a different digest and the same signature recovers a different
address.

Tests sign with `vm.sign` using a known test private key (`0xA11CE`, test
only — never use for real funds), which is the same ECDSA operation a
wallet performs.

## Files

- `src/MessageVerifier191.sol`
- `test/MessageVerifier191.t.sol`

## How to run

```bash
export PATH="$HOME/.foundry/bin:$PATH"
cd "Assignment 11 EIP-191 Signed Data"
forge test --match-path 'test/*.t.sol' -vv
```

## What the tests prove

4 tests, all passing. Message: `"I approve this payment"`.

- `test_ValidSignatureRecoversSigner` — the signature recovers the signer's
  address and `verify` returns true.
- `test_ChangingOneWordBreaksSignature` — changing "approve" to "reject"
  makes the same signature recover a different address; `verify` is false.
- `test_WrongExpectedSignerFails` — a valid signature does not verify
  against someone else's address.
- `test_InvalidSignatureLengthReverts` — malformed signatures are rejected.

## Setup

Requires [Foundry](https://book.getfoundry.sh/getting-started/installation).

```bash
forge install foundry-rs/forge-std
forge install OpenZeppelin/openzeppelin-contracts@v5.1.0
forge build
forge test
```
