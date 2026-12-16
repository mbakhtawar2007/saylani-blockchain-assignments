# Assignment 11: EIP-191 Signed Data

**Student:** Muhammad Bakhtawar
**Course:** Saylani Tech Bootcamps — Blockchain 8.0

## Objective

To check a signed message inside a contract. A person signs a message with their wallet, and the contract finds out who signed it.

## What I made

- Contract: `src/MessageVerifier191.sol`
- `getMessageHash()` makes the hash of the message.
- `recoverSigner()` returns the address that signed the message.
- `verify()` checks if the signer is the expected person.

## How to run

```bash
cd "Assignment 11 EIP-191 Signed Data"
forge test
```

## Tests

4 tests, all passing. They check that:

- a correct signature gives back the signer's address
- changing one word of the message breaks the signature
- a wrong expected signer fails the check
- a signature with the wrong length fails
