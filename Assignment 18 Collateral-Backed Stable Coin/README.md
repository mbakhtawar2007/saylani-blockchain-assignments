# Assignment 18: Collateral-Backed Stable Coin

**Student:** Muhammad Bakhtawar
**Course:** Saylani Tech Bootcamps — Blockchain 8.0

## Objective

To mint a stable coin backed by collateral. A user locks collateral worth more than the coins they mint, so the coin keeps its value.

## What I made

- Contracts: `src/A18DSCEngine.sol` (main logic) and `src/A18DecentralizedStableCoin.sol` (the coin).
- `depositCollateralAndMintDsc()` locks collateral and mints stable coins.
- The contract checks the collateral value with a price feed, and does not allow minting more than the collateral can support.
- `burnDsc()` and `redeemCollateral()` let the user repay coins and take collateral back.
- Note: the collateral token and price feed use local mocks for learning, not a real testnet deployment.

## How to run

```bash
cd "Assignment 18 Collateral-Backed Stable Coin"
forge test
```

## Tests

10 tests, all passing. They check that:

- depositing collateral and minting works
- minting more than the collateral supports fails
- if the price falls, the position becomes unsafe
- burning coins and taking collateral back works
