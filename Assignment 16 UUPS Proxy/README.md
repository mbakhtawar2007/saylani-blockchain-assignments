# Assignment 16: UUPS Proxy

**Student:** Muhammad Bakhtawar  
**Course:** Saylani Tech Bootcamps — Blockchain 8.0  
**Assignment list prepared by:** Muhammad Sameer

# Assignment 16 — UUPS upgradeable proxy

## Objective
Deploy a counter behind a UUPS proxy, set its value through the proxy,
upgrade to a second implementation that adds a function, then use the same
proxy address to check the old value and try the new function.

## Design
- **`CounterUUPSV1A16`** — V1 implementation. Inherits OpenZeppelin
  `Initializable` and `UUPSUpgradeable`. State: `value`, `owner`.
  `initialize(initialValue, owner)` replaces the constructor (constructors
  run in the implementation's context, not the proxy's); the real
  constructor calls `_disableInitializers()` so the bare implementation can
  never be initialized/taken over. `_authorizeUpgrade` only allows the
  `owner` recorded in proxy storage.
- **`CounterUUPSV2A16`** — V2 implementation. Inherits V1 (identical storage
  layout by construction), adds `incrementBy(uint256)` and `doubleValue()`,
  and `version()` now returns 2. No new state variables.
- **Proxy** — OpenZeppelin `ERC1967Proxy`, deployed with the V1 address and
  the encoded `initialize(10, owner)` call, so initialization happens
  atomically in the proxy constructor. Users always talk to the proxy
  address; the proxy delegatecalls (Assignment 15) into whichever
  implementation the ERC-1967 implementation slot points at. UUPS means the
  upgrade function itself lives in the implementation (`upgradeToAndCall`),
  not in the proxy.

Note on dependencies: this repo vendors `openzeppelin-contracts` v5.1.0,
which contains `UUPSUpgradeable`, `Initializable` and `ERC1967Proxy` but
**not** `OwnableUpgradeable` (that is in the separate
`openzeppelin-contracts-upgradeable` repo). Ownership is therefore a plain
`owner` variable set in `initialize()` and checked in `_authorizeUpgrade` —
exactly what `OwnableUpgradeable` would wrap.

## Storage layout (in the proxy)
| Slot | Variable |
|---|---|
| 0 | `value` |
| 1 | `owner` |
| 2–49 | `__gap` (reserved so future versions can add variables safely) |
| `0x360894a13ba1a3210667c828492db98dca3e2076cc3735a920a3ca505d382bbc` | ERC-1967 implementation address |

`Initializable` keeps its state in an ERC-7201 namespaced slot and
`UUPSUpgradeable` holds only an immutable, so neither consumes a sequential
slot. V2 inherits V1, so slots 0/1 mean the same thing before and after the
upgrade — that is why the value survives.

## Files
- `src/CounterUUPSV1A16.sol`
- `src/CounterUUPSV2A16.sol`
- `test/Assignment16UUPS.t.sol`

## How to run
```bash
export PATH="$HOME/.foundry/bin:$PATH"
cd "Assignment 16 UUPS Proxy"
forge test --match-path "test/*" -vv
```

## What the tests prove
1. `test_InitializedThroughProxy` — initial value/owner/version read through
   the proxy; implementation slot points at V1.
2. `test_SetValueThroughProxy` — writes through the proxy land in proxy
   storage; the bare implementation's own `value` stays 0.
3. `test_UpgradeToV2PreservesStateAndAddsFunctions` — owner upgrades;
   **same proxy address**, value 42 and owner preserved, `version()` = 2,
   implementation slot now points at V2, new `incrementBy`/`doubleValue`
   work on the preserved state, old V1 functions still work.
4. `test_NonOwnerUpgradeReverts` — an attacker's upgrade reverts with
   `NotOwner` and the proxy stays on V1.
5. `test_DirectInitializeOnImplementationReverts` — initializing the bare
   implementation reverts (initializers disabled).
6. `test_ReinitializeProxyReverts` — the proxy cannot be initialized twice.

## Setup

Requires [Foundry](https://book.getfoundry.sh/getting-started/installation).

```bash
forge install foundry-rs/forge-std
forge install OpenZeppelin/openzeppelin-contracts@v5.1.0
forge build
forge test
```
