# Assignment 10: MultiSig Wallet

**Student:** Muhammad Bakhtawar
**Course:** Saylani Tech Bootcamps — Blockchain 8.0

## Objective

To make a wallet shared by 3 owners, where a payment needs approval from at least 2 of them.

## What I made

- Contract: `src/MultiSigWallet10.sol`
- `submitTransaction()` proposes a payment.
- `approveTransaction()` lets an owner approve the payment.
- `executeTransaction()` sends the payment after 2 approvals.

## How to run

```bash
cd "Assignment 10 Multisignature Wallet"
forge test
```

## Tests

5 tests, all passing. They check that:

- one approval is not enough to pay
- two different approvals execute the payment
- the same owner cannot approve twice
- a person who is not an owner cannot submit or approve
