# Assignment 6: NFT Marketplace

**Student:** Muhammad Bakhtawar
**Course:** Saylani Tech Bootcamps — Blockchain 8.0

## Objective

To sell NFTs for tokens: the buyer pays 5 tokens and receives a new NFT.

## What I made

- Contract: `src/A06NftMarketplace.sol` (it also contains the payment token and the NFT used here).
- The price of one NFT is 5 tokens.
- The buyer first approves the marketplace to spend 5 tokens.
- `buy()` takes the 5 tokens and mints the NFT to the buyer.

## How to run

```bash
cd "Assignment 6 NFT Marketplace"
forge test
```

## Tests

6 tests, all passing. They check that:

- the price is 5 tokens
- paying 5 tokens gives the buyer an NFT
- buying without approval fails
- buying with less balance than the price fails
