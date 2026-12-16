# Assignment 6: NFT Marketplace

**Student:** Muhammad Bakhtawar  
**Course:** Saylani Tech Bootcamps — Blockchain 8.0  
**Assignment list prepared by:** Muhammad Sameer

# Assignment 6 — NFT Marketplace

## Objective

Build the class minting marketplace. A user approves five ERC-20 tokens, pays
them to the marketplace, and receives one newly minted NFT. Check the payment
and the owner of the new token ID.

## Design

Three contracts work together (all in `src/A06NftMarketplace.sol`):

1. **`A06PaymentToken`** — the ERC-20 token buyers pay with (Assignment 4's
   pattern; initial supply minted to the deployer).
2. **`A06MarketplaceNft`** — the ERC-721 collection (Assignment 5's pattern).
   Only its owner may mint.
3. **`A06NftMarketplace`** — the marketplace. Its constructor takes the payment
   token's address and **deploys the NFT collection itself**, making the
   marketplace the collection's owner and therefore the only possible minter:
   an NFT from this collection can only ever be obtained by paying.

The price is a constant: `PRICE = 5 ether`, i.e. exactly five whole ERC-20
tokens (18 decimals). The purchase flow is the standard two-step ERC-20
payment pattern:

1. The buyer calls `token.approve(marketplace, 5 ether)` — granting the
   marketplace a limited allowance of exactly five tokens.
2. The buyer calls `marketplace.buy()`. Inside, the marketplace first pulls
   the payment with `safeTransferFrom(buyer, marketplace, PRICE)` and only
   then mints a brand-new NFT to the buyer, emitting
   `NftPurchased(buyer, tokenId, price)`.

Taking payment *before* minting matters: if the buyer never approved, approved
less than five tokens, or holds fewer than five tokens, `transferFrom` reverts,
the whole transaction is rolled back, and no NFT is created. There is no state
in which someone gets an NFT without paying, or pays without receiving the NFT
— the transaction is atomic.

## Files

- `src/A06NftMarketplace.sol` — payment token, NFT collection and
  marketplace.
- `test/A06NftMarketplace.t.sol` — Foundry tests.

## How to run

```bash
export PATH="$HOME/.foundry/bin:$PATH"
cd "Assignment 6 NFT Marketplace"
forge test --match-path 'test/*.t.sol' -vv
```

## What the tests prove

- The price is exactly five tokens and the marketplace is wired to the right
  payment token.
- The full assignment flow: the buyer approves 5 tokens, calls `buy()`, and
  receives newly minted token ID 1. The **payment is checked** — the buyer's
  balance drops by 5, the marketplace's rises by 5, and the allowance is fully
  consumed — and the **owner is checked**: `ownerOf(1)` is the buyer.
- A second purchase mints the next distinct ID (2) and takes another 5 tokens.
- Buying **without any approval** reverts and mints nothing.
- Approving only 4 tokens (below the price) reverts and mints nothing.
- Approving 5 tokens while holding only 3 reverts on insufficient balance and
  mints nothing.

## Setup

Requires [Foundry](https://book.getfoundry.sh/getting-started/installation).

```bash
forge install foundry-rs/forge-std
forge install OpenZeppelin/openzeppelin-contracts@v5.1.0
forge build
forge test
```
