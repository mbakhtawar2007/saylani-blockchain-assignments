# Assignment 19: Custom Stable Coin UUPS ($1 Minting Fee)

**Student:** Muhammad Bakhtawar  
**Course:** Saylani Tech Bootcamps — Blockchain 8.0  
**Assignment list prepared by:** Muhammad Sameer

# Assignment 19 — Custom Stablecoin-Minting Fee and UUPS Upgrade

## Objective
Build a collateral-backed stablecoin that charges a flat **$1 fee per
successful mint**, sent to a treasury. Deploy V1 (fee-free minting) behind a
UUPS proxy, open a borrower position, upgrade the engine to V2 (introduces
the fee), and verify the proxy address, collateral and debt are preserved and
the next mint sends $1 to the treasury.

## Fee mechanism (exact)
The fee is **deducted from the mint proceeds**:
- `mint(amount)` requires `amount > fee`.
- Borrower debt increases by the full `amount`.
- Borrower receives `amount − fee` stablecoins.
- Treasury receives `fee` = `1e18` stablecoin units (exactly $1).
- Total minted = `amount`, so supply stays equal to total debt.
In V1 `mintFee()` returns 0 (borrower receives the full amount, treasury
receives nothing). In V2 `mintFee()` returns `1e18`. The fee is flat per
mint call, not proportional: minting 100 then 50 pays $1 + $1 = $2 total.

## Design
- `A19EngineV1` — UUPS-upgradeable engine (`Initializable` +
  `UUPSUpgradeable` from OpenZeppelin; ownership is a plain storage variable
  because the upgradeable-contracts package is not in this repo). All state
  (collateral token, price feed, stablecoin, treasury, owner, per-user
  collateral and debt) lives in the **proxy**. `initialize(...)` runs once
  through the proxy; the implementation constructor disables initializers.
  Same economics as Assignment 18: 50% liquidation threshold, min HF `1e18`,
  Chainlink-style mock feed.
- `A19EngineV2 is A19EngineV1` — overrides only `mintFee()` (0 → `1e18`) and
  `version()` (1 → 2). It adds **no state variables**, so the storage layout
  is identical to V1 by construction; the only new item is a constant.
- `A19StableCoin` — ERC20 whose mint/burn owner is set to the **proxy
  address**, so minting permission survives the upgrade untouched.
- Upgrade path: owner calls `upgradeToAndCall(newImplementation, "")` on the
  proxy; `_authorizeUpgrade` is `onlyOwner`.
- Mocks (`A19Mocks.sol`): mock WETH + mock 8-decimal price feed, local only.

## Files
- `src/A19EngineV1.sol`, `src/A19EngineV2.sol`
- `src/A19StableCoin.sol`, `src/A19Mocks.sol`
- `test/A19UUPSFeeUpgradeTest.t.sol`

## How to run
```bash
export PATH="$HOME/.foundry/bin:$PATH"
cd "Assignment 19 Custom Stable Coin UUPS"
forge test --match-path "test/*" -vv
```

## What the tests prove (8 tests)
- V1: version 1, fee 0; deposit 10 WETH + mint 1,000 → borrower gets the full
  1,000, treasury gets 0.
- Upgrade: proxy address unchanged, version becomes 2, fee becomes `1e18`;
  collateral (10 WETH), debt (1,000), health factor, borrower balance,
  treasury and owner all preserved; collateral still physically held by proxy.
- V2 mint of 100 → borrower +99, treasury +1 ($1), debt +100; a second mint
  of 50 → treasury +1 more (flat per mint).
- V2 mint of exactly `1e18` or less reverts (`MintAmountNotAboveFee`).
- Non-owner cannot upgrade; engine cannot be re-initialized after upgrade.
- Burn/redeem still work after upgrade; over-minting reverts in both versions.

## Limitations
No liquidation function in this engine (Assignment 18 covers liquidation);
treasury is fixed at initialization; mock feed/WETH are local-only.

## Setup

Requires [Foundry](https://book.getfoundry.sh/getting-started/installation).

```bash
forge install foundry-rs/forge-std
forge install OpenZeppelin/openzeppelin-contracts@v5.1.0
forge build
forge test
```
