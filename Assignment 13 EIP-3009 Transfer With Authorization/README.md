# Assignment 13: EIP-3009 Transfer With Authorization

**Student:** Muhammad Bakhtawar
**Course:** Saylani Tech Bootcamps — Blockchain 8.0

## Objective

To move tokens using a signed permission. The token owner signs the transfer, and another person can submit it, so the owner does not pay the gas.

## What I made

- Contract: `src/AuthorizationToken13.sol`
- The owner signs the recipient, amount, a valid time window, and a one-time number (nonce).
- `transferWithAuthorization()` checks the signature and moves the tokens.
- `cancelAuthorization()` lets the owner cancel a permission before it is used.

## How to run

```bash
cd "Assignment 13 EIP-3009 Transfer With Authorization"
forge test
```

## Tests

6 tests, all passing. They check that:

- another person can submit the owner's signed permission
- the same permission cannot be used twice
- an expired permission fails
- changing the amount after signing fails
