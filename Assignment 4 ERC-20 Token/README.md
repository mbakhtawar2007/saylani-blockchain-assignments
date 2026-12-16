# Assignment 4: ERC-20 Token

**Student:** Muhammad Bakhtawar  
**Course:** Saylani Tech Bootcamps — Blockchain 8.0  
**Assignment list prepared by:** Muhammad Sameer

# Assignment 4 — ERC-20 Token

## Objective

Create a fungible token. Transfer tokens between two wallets, then use
`approve` and `transferFrom` to let another address spend a limited amount.

## Design

`A04Token` extends OpenZeppelin's audited `ERC20` implementation rather than
re-implementing the standard by hand. The constructor takes a name, a symbol
and an initial supply in whole tokens, and mints the whole supply
(`supply × 10^18`, the standard 18 decimals) to the deployer. There is no
further minting, so the supply is fixed.

The ERC-20 standard gives two ways to move tokens:

1. **`transfer(to, amount)`** — the holder moves their own tokens directly.
2. **`approve(spender, amount)` + `transferFrom(from, to, amount)`** — the
   holder grants a *spender* an **allowance**: permission to move up to a
   limited amount of the holder's tokens. Each `transferFrom` reduces the
   remaining allowance by exactly what was spent, and any attempt to spend
   beyond the allowance (or beyond the holder's balance) reverts. This
   two-step pattern is what lets contracts like the Assignment 6 marketplace
   pull an exact payment from a buyer without ever having custody of the
   buyer's whole balance.

"Fungible" means every token is identical and interchangeable — 1 BKT is
exactly like any other 1 BKT, just as one rupee coin equals another. Contrast
with Assignment 5's NFTs, where each token ID is unique.

## Files

- `src/A04Token.sol` — the token (name/symbol/supply are
  constructor parameters; tests use "Bakhtawar Token" / "BKT" / 1,000).
- `test/A04Token.t.sol` — Foundry tests.

## How to run

```bash
export PATH="$HOME/.foundry/bin:$PATH"
cd "Assignment 4 ERC-20 Token"
forge test --match-path 'test/*.t.sol' -vv
```

## What the tests prove

- Name, symbol, 18 decimals, total supply and the deployer's starting balance
  are correct.
- `transfer` moves 250 BKT from wallet 1 to wallet 2; balances update and
  total supply is unchanged (transfers create and destroy nothing).
- Transferring more than the sender's balance reverts with
  `ERC20InsufficientBalance`.
- `approve` grants a 100 BKT allowance; the spender's `transferFrom` of 60 BKT
  succeeds and leaves exactly 40 BKT of allowance.
- Spending beyond the allowance (101 of 100 approved), or with no approval at
  all, reverts with `ERC20InsufficientAllowance` and moves nothing.
- The allowance can be consumed across two spends (70 + 30), after which even
  1 wei more reverts — the approved limit is a hard cap.

## Setup

Requires [Foundry](https://book.getfoundry.sh/getting-started/installation).

```bash
forge install foundry-rs/forge-std
forge install OpenZeppelin/openzeppelin-contracts@v5.1.0
forge build
forge test
```
