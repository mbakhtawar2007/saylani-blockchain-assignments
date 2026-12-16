# Assignment 7: Factory Contract

**Student:** Muhammad Bakhtawar  
**Course:** Saylani Tech Bootcamps — Blockchain 8.0  
**Assignment list prepared by:** Muhammad Sameer

# Assignment 7 — Factory Contract

## Objective

Build a factory that deploys a new ERC-20 token, NFT collection, and
marketplace in one transaction. Record their addresses so each creator can
find their own projects.

## Design

A **factory** is a contract whose job is to deploy other contracts. Instead of
every creator manually deploying and wiring three contracts (and possibly
wiring them wrong), one call to `A07ProjectFactory.createProject(...)` does
everything atomically, in a single transaction:

1. Deploys **`A07Token`** (ERC-20) with the creator's chosen name, symbol and
   supply — the supply is minted straight to the creator.
2. Deploys **`A07NftCollection`** (ERC-721) with the chosen collection name and
   symbol. The factory briefly owns it so it can do the wiring.
3. Deploys **`A07Marketplace`** pointing at that token and that collection
   (the Assignment 6 minting marketplace: approve 5 tokens, `buy()`, receive a
   newly minted NFT).
4. Authorises the marketplace as the collection's only `minter`, then hands
   collection ownership to the creator. After this, not even the creator can
   mint directly — NFTs only come from paying the marketplace, exactly as in
   Assignment 6.
5. **Records the project**: a `Project` struct (creator, token address, NFT
   collection address, marketplace address, creation timestamp) is appended to
   the global `allProjects` list *and* to a per-creator list, and a
   `ProjectCreated` event is emitted.

Creators find their own projects with `getProjectsByCreator(address)` (or count
them with `projectCountOf(address)`); `totalProjects()` counts everything the
factory has ever made. Empty token/collection names revert, so a project can
never be recorded half-configured — and because deployment, wiring and
recording happen in one transaction, either the whole project exists and is
recorded, or nothing happened at all.

## Files

- `src/A07ProjectFactory.sol` — `A07Token`, `A07NftCollection`,
  `A07Marketplace` and `A07ProjectFactory`.
- `test/A07ProjectFactory.t.sol` — Foundry tests.

## How to run

```bash
export PATH="$HOME/.foundry/bin:$PATH"
cd "Assignment 7 Factory Contract"
forge test --match-path 'test/*.t.sol' -vv
```

## What the tests prove

- One `createProject` call deploys all three contracts at distinct non-zero
  addresses, correctly wired (marketplace → token and collection, collection's
  minter is the marketplace, collection owner is the creator, token supply
  sits with the creator), and the addresses are recorded against the creator.
- Each creator finds only their own projects: after Alice creates two projects
  and Bob one, Alice's list has her two (at different addresses), Bob's has his
  one, the total is three, and an address that created nothing gets an empty
  list.
- A factory-created project works end to end: the creator approves 5 of the new
  tokens, buys from the new marketplace, and owns newly minted token ID 1,
  with the 5 tokens now held by the marketplace.
- Only the marketplace can mint from a factory-created collection — even the
  collection owner minting directly reverts.
- Creating a project with an empty token or collection name reverts and
  records nothing.

## Setup

Requires [Foundry](https://book.getfoundry.sh/getting-started/installation).

```bash
forge install foundry-rs/forge-std
forge install OpenZeppelin/openzeppelin-contracts@v5.1.0
forge build
forge test
```
