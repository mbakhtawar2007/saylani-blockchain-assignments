# Assignment 8: Foundry Development

**Student:** Muhammad Bakhtawar
**Course:** Saylani Tech Bootcamps — Blockchain 8.0

## Objective

To learn the Foundry tools: Forge builds and tests contracts, Anvil runs a local blockchain, and Cast reads and sends transactions from the terminal.

## What I made

- Contract: `src/Counter08.sol`, a simple counter.
- `increment()` adds 1, `decrement()` subtracts 1, and `incrementBy()` adds a given number.
- Deploy script: `script/DeployCounter.s.sol`, used to deploy the counter on a local Anvil chain.
- With Cast I read the counter value and called its functions from the terminal.

## How to run

```bash
cd "Assignment 8 Foundry Development"
forge test
```

## Tests

4 tests, all passing. They check that:

- increment works
- decrement at zero fails
- increment by zero fails
- decrement works after an increment
