# Assignment 20: Chainlink CCIP Token Bridge

**Student:** Muhammad Bakhtawar
**Course:** Saylani Tech Bootcamps — Blockchain 8.0

## Objective

To send tokens from one chain to another using Chainlink CCIP. The tokens are burned on the first chain and minted on the second chain.

## What I made

- Contracts: `src/A20CCIPSender.sol`, `src/A20CCIPReceiver.sol` and `src/A20BridgeToken.sol`.
- `sendTokens()` burns the tokens and sends the CCIP message, after checking the fee.
- `ccipReceive()` on the other side mints the same amount to the receiver.
- Each transfer gets its own message ID.
- Note: the CCIP router uses a local mock for learning, not a real testnet deployment.

## How to run

```bash
cd "Assignment 20 Chainlink CCIP Token Bridge"
forge test
```

## Tests

8 tests, all passing. They check that:

- sending burns on the source and mints on the destination
- the fee is checked and extra fee is returned
- sending with too little fee fails
- only the router can deliver the message
