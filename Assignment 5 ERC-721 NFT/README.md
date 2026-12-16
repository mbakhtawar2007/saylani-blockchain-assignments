# Assignment 5: ERC-721 NFT

**Student:** Muhammad Bakhtawar
**Course:** Saylani Tech Bootcamps — Blockchain 8.0

## Objective

To make an NFT contract. ERC-721 is the standard for NFTs, where each token is unique and has its own ID.

## What I made

- Contract: `src/A05Nft.sol`, built with OpenZeppelin's ERC-721.
- `mint()` creates a new NFT with the next token ID. Only the owner can mint.
- `transferFrom()` sends an NFT to another wallet.
- `ownerOf()` tells who owns a token ID.

## How to run

```bash
cd "Assignment 5 ERC-721 NFT"
forge test
```

## Tests

5 tests, all passing. They check that:

- two NFTs get two different token IDs
- after a transfer, `ownerOf()` shows the new owner
- a person who is not the owner cannot mint
- nobody can transfer someone else's NFT
