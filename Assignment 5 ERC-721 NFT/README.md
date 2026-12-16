# Assignment 5: ERC-721 NFT

**Student:** Muhammad Bakhtawar  
**Course:** Saylani Tech Bootcamps — Blockchain 8.0  
**Assignment list prepared by:** Muhammad Sameer

# Assignment 5 — ERC-721 NFT

## Objective

Mint two NFTs with distinct token IDs. Transfer one to another wallet and use
`ownerOf` to show who owns each token afterward.

## Design

`A05Nft` extends OpenZeppelin's `ERC721` (the non-fungible token standard) and
`Ownable` (only the collection owner may mint).

- A private counter issues token IDs sequentially starting at 1, so every mint
  creates a token with a **distinct** ID that has never existed before — the
  defining difference from Assignment 4's fungible ERC-20, where units are
  interchangeable and only balances matter.
- `mint(to)` uses `_safeMint`, which additionally checks that a receiving
  *contract* knows how to handle ERC-721 tokens, so NFTs cannot be
  accidentally locked forever in a contract that cannot move them. It emits
  `NftMinted(to, tokenId)` and returns the new ID.
- Ownership is tracked per token ID: `ownerOf(tokenId)` returns the single
  address that owns that specific token, and `balanceOf(address)` counts how
  many tokens an address holds.
- The owner of a token can `transferFrom` it to another wallet; after the
  transfer `ownerOf` reports the new owner for that ID only — the seller's
  other tokens are unaffected. Transferring a token you do not own (and have
  no approval for) reverts, as does asking `ownerOf` about a token ID that was
  never minted.

## Files

- `src/A05Nft.sol` — the NFT collection (tests name it
  "Mohenjo Seal" / "SEAL").
- `test/A05Nft.t.sol` — Foundry tests.

## How to run

```bash
export PATH="$HOME/.foundry/bin:$PATH"
cd "Assignment 5 ERC-721 NFT"
forge test --match-path 'test/*.t.sol' -vv
```

## What the tests prove

- Two mints produce distinct token IDs (1 and 2), both owned by the recipient,
  whose balance is 2; the next ID to be issued is 3.
- After transferring token 1 to a second wallet, `ownerOf(1)` is the new
  wallet while `ownerOf(2)` is still the original holder; balances update to
  1 and 1.
- A non-owner cannot mint.
- A wallet cannot transfer someone else's NFT without approval — the call
  reverts and ownership is unchanged.
- `ownerOf` for a nonexistent token ID reverts with `ERC721NonexistentToken`.

## Setup

Requires [Foundry](https://book.getfoundry.sh/getting-started/installation).

```bash
forge install foundry-rs/forge-std
forge install OpenZeppelin/openzeppelin-contracts@v5.1.0
forge build
forge test
```
