# Assignment 4: ERC-20 Token

**Student:** Muhammad Bakhtawar
**Course:** Saylani Tech Bootcamps — Blockchain 8.0

## Objective

To make a simple ERC-20 token. ERC-20 is the common standard for fungible tokens, where every token is the same.

## What I made

- Contract: `src/A04Token.sol`, built with OpenZeppelin's ERC-20.
- The full supply is minted to the deployer when the contract is created.
- `transfer()` sends tokens to another wallet.
- `approve()` and `transferFrom()` let another address spend a limited amount for you.

## How to run

```bash
cd "Assignment 4 ERC-20 Token"
forge test
```

## Tests

7 tests, all passing. They check that:

- the deployer receives the full supply
- tokens move between two wallets
- spending more than the balance fails
- spending more than the approved amount fails
