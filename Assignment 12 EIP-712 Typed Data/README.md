# Assignment 12: EIP-712 Typed Data

**Student:** Muhammad Bakhtawar
**Course:** Saylani Tech Bootcamps — Blockchain 8.0

## Objective

To check a signed payment message. EIP-712 signs clear data with named fields, so the user sees what they are signing.

## What I made

- Contract: `src/PaymentVerifier712.sol`
- The signed message is a Payment with a recipient and an amount.
- `hashPayment()` makes the hash of this payment data.
- `verify()` checks that the signature matches the payment.

## How to run

```bash
cd "Assignment 12 EIP-712 Typed Data"
forge test
```

## Tests

5 tests, all passing. They check that:

- a correct signature verifies
- a wrong amount fails
- a wrong recipient fails
- a signature made for another contract or chain fails
