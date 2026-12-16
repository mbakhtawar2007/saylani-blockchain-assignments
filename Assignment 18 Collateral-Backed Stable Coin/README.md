# Assignment 18: Collateral-Backed Stable Coin

**Student:** Muhammad Bakhtawar  
**Course:** Saylani Tech Bootcamps — Blockchain 8.0  
**Assignment list prepared by:** Muhammad Sameer

# Assignment 18 — Collateral-Backed Stablecoin (Patrick Collins style)

## Objective
Deposit collateral (mock WETH), value it with a Chainlink-style price feed,
mint a dollar-targeting stablecoin (DSC), show that a price drop lowers the
borrower's health factor, and that liquidation becomes possible when the
health factor falls below 1.

## Design
- `A18DecentralizedStableCoin` — ERC20 stablecoin. Only its owner may mint/burn;
  ownership is transferred to the engine after deployment, so only the engine
  can create or destroy DSC.
- `A18DSCEngine` — single-collateral engine (simplification of Patrick Collins'
  multi-collateral design):
  - `depositCollateral(amount)` / `mintDsc(amount)` / `depositCollateralAndMintDsc(...)`
  - `burnDsc(amount)`, `redeemCollateral(amount)`, `redeemCollateralForDsc(...)`
  - `liquidate(user, debtToCover)` — liquidator pays DSC (burned, reducing the
    user's debt) and receives collateral worth the covered debt **plus a 10%
    liquidation bonus**. Reverts if the position is healthy (HF ≥ 1) or if the
    health factor does not improve.
  - Pricing: `getUsdValue(amount)` and `getTokenAmountFromUsd(usd)` read the
    feed's 8-decimal answer and scale it to 18 decimals.
  - **Liquidation threshold 50%**: debt may be at most 50% of collateral USD
    value. Health factor = (collateralValue × 50%) / debt; minimum HF = `1e18`.
    Example: 10 WETH at $2,000 = $20,000 collateral → max 10,000 DSC.
- `A18AggregatorV3Interface` — minimal subset of Chainlink's real
  `AggregatorV3Interface` (same function shapes).
- Mocks (`A18Mocks.sol`): `A18MockWETH` (freely mintable ERC20) and
  `A18MockV3Aggregator` (settable 8-decimal price). **Mocks are for local
  testing only** — a real deployment would use actual WETH and the real
  Chainlink ETH/USD feed address for the network.

## Files
- `src/A18DecentralizedStableCoin.sol`
- `src/A18DSCEngine.sol`
- `src/A18AggregatorV3Interface.sol`
- `src/A18Mocks.sol`
- `test/A18DSCEngineTest.t.sol`

## How to run
```bash
export PATH="$HOME/.foundry/bin:$PATH"
cd "Assignment 18 Collateral-Backed Stable Coin"
forge test --match-path "test/*" -vv
```

## What the tests prove (10 tests)
- Feed valuation: 1 WETH = $2,000; `getTokenAmountFromUsd` inverts it.
- Deposit + mint happy path: 10 WETH, mint 1,000 DSC, HF = 10.
- Minting 10,001 DSC against $20,000 collateral reverts (breaks HF);
  minting exactly 10,000 succeeds with HF = 1.
- Price drop $2,000 → $900 lowers HF from 2.0 to 0.9 (< 1, liquidatable).
- Liquidating a healthy position reverts.
- Liquidation of the unhealthy position: covering 1,000 DSC of debt pays the
  liquidator 1000/900 WETH + 10% bonus, user debt falls to 4,000, HF improves.
- Burn and redeem flows; redeeming so much that HF would break reverts.
- Only the engine (DSC owner) can mint DSC.

## Limitations
Single collateral type; no stale-price check on the feed; liquidation requires
the position to still hold enough collateral to pay debt + bonus.

## Setup

Requires [Foundry](https://book.getfoundry.sh/getting-started/installation).

```bash
forge install foundry-rs/forge-std
forge install OpenZeppelin/openzeppelin-contracts@v5.1.0
forge build
forge test
```
