# Assignment 17: Wrapped Ethereum (WETH)

**Student:** Muhammad Bakhtawar
**Course:** Saylani Tech Bootcamps — Blockchain 8.0

## Objective

To wrap ETH into an ERC-20 token. 1 ETH deposited gives 1 WETH token, and WETH can be changed back into ETH.

## What I made

- Contract: `src/WrappedEtherA17.sol`
- `deposit()` takes ETH and mints the same amount of WETH.
- `withdraw()` burns WETH and returns the ETH.
- Sending ETH directly to the contract also deposits it.

## How to run

```bash
cd "Assignment 17 Wrapped Ethereum"
forge test
```

## Tests

9 tests, all passing. They check that:

- depositing mints WETH one-to-one
- withdrawing part or all of the balance works
- withdrawing more than the balance fails
- depositing zero ETH fails
