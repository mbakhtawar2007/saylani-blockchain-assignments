# Assignment 21: Custom Cross-Chain Bridge

**Student:** Muhammad Bakhtawar
**Course:** Saylani Tech Bootcamps — Blockchain 8.0

## Objective

To make my own simple bridge. Tokens are burned on the first chain, and after a trusted relayer confirms it, the same amount is minted on the second chain.

## What I made

- Contracts: `src/A21SourceBridge.sol`, `src/A21DestinationBridge.sol` and `src/A21BridgeToken.sol`.
- `initiateTransfer()` burns the tokens and saves a record with a unique transfer ID.
- `processTransfer()` lets only the relayer mint the tokens on the other chain.
- Each transfer ID can be processed only once.

## How to run

```bash
cd "Assignment 21 Custom Cross-Chain Bridge"
forge test
```

## Tests

7 tests, all passing. They check that:

- the full bridge flow moves the balance correctly
- the same transfer cannot be processed twice
- a person who is not the relayer cannot process a transfer
- zero amount or zero recipient fails
