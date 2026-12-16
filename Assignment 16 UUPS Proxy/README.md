# Assignment 16: UUPS Proxy

**Student:** Muhammad Bakhtawar
**Course:** Saylani Tech Bootcamps — Blockchain 8.0

## Objective

To upgrade a contract without changing its address. Users talk to a proxy contract, and the owner can point the proxy to a new version.

## What I made

- Contracts: `src/CounterUUPSV1A16.sol` (version 1) and `src/CounterUUPSV2A16.sol` (version 2).
- Version 1 is a counter with `increment()` and `setValue()`.
- Version 2 adds `incrementBy()` and `doubleValue()`.
- After the upgrade, the saved value stays the same and the new functions work.

## How to run

```bash
cd "Assignment 16 UUPS Proxy"
forge test
```

## Tests

6 tests, all passing. They check that:

- the counter works through the proxy
- upgrading to version 2 keeps the saved value
- a person who is not the owner cannot upgrade
- the contract cannot be initialized twice
