# Assignment 19: Custom Stable Coin UUPS

**Student:** Muhammad Bakhtawar
**Course:** Saylani Tech Bootcamps — Blockchain 8.0

## Objective

To make an upgradeable stable coin. Version 1 mints with no fee, and after upgrading, version 2 charges a flat $1 fee on every mint.

## What I made

- Contracts: `src/A19EngineV1.sol`, `src/A19EngineV2.sol` and `src/A19StableCoin.sol`.
- `depositCollateralAndMint()` locks collateral and mints stable coins.
- In version 2, a $1 fee is taken from each mint and sent to the treasury.
- Only the owner can upgrade, and user collateral and debt stay safe after the upgrade.
- Note: the collateral token and price feed use local mocks for learning, not a real testnet deployment.

## How to run

```bash
cd "Assignment 19 Custom Stable Coin UUPS"
forge test
```

## Tests

8 tests, all passing. They check that:

- version 1 mints with no fee
- after the upgrade, collateral and debt are preserved
- version 2 takes the $1 fee on minting
- a person who is not the owner cannot upgrade
