# Assignment 10: MultiSig Wallet

**Student:** Muhammad Bakhtawar  
**Course:** Saylani Tech Bootcamps — Blockchain 8.0  
**Assignment list prepared by:** Muhammad Sameer

# Assignment 10 — Multisignature wallet

## Objective

Build a wallet with three owners that requires two distinct approvals to
send a payment. Show that one approval is insufficient and that a completed
payment can execute only once.

## Design

- The constructor requires exactly 3 distinct, non-zero owners.
- `submitTransaction(to, value, data)` — an owner proposes a payment
  (submitting does not count as an approval).
- `approveTransaction(txId)` — an owner approves; each owner can approve a
  given payment only once, so the 2 approvals must come from 2 distinct
  owners.
- `executeTransaction(txId)` — reverts below 2 approvals; sets
  `executed = true` before the external call, so a completed payment can
  never execute again (including via reentrancy).
- Non-owners cannot submit, approve, or execute.
- The wallet receives ETH via `receive()`.

## Files

- `src/MultiSigWallet10.sol`
- `test/MultiSigWallet10.t.sol`

## How to run

```bash
export PATH="$HOME/.foundry/bin:$PATH"
cd "Assignment 10 Multisignature Wallet"
forge test --match-path 'test/*.t.sol' -vv
```

## What the tests prove

5 tests, all passing (wallet funded with 10 ETH, payment of 1 ETH):

- `test_OneApprovalIsInsufficient` — executing with 1 approval reverts with
  `MultiSig10__NotEnoughApprovals(1, 2)`; recipient gets nothing.
- `test_TwoDistinctApprovalsExecutePayment` — approvals from owner1 + owner2
  let owner3 execute; recipient receives exactly 1 ETH.
- `test_CompletedPaymentExecutesOnlyOnce` — a second execution reverts with
  `MultiSig10__AlreadyExecuted`; the recipient was paid exactly once.
- `test_SameOwnerCannotApproveTwice` — duplicate approval reverts, so one
  owner cannot reach the threshold alone.
- `test_NonOwnerCannotSubmitApproveOrExecute` — an outsider is rejected by
  all three functions.

## Setup

Requires [Foundry](https://book.getfoundry.sh/getting-started/installation).

```bash
forge install foundry-rs/forge-std
forge install OpenZeppelin/openzeppelin-contracts@v5.1.0
forge build
forge test
```
