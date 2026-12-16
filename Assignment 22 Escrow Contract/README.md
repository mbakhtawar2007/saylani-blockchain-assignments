# Assignment 22: Escrow Contract

**Student:** Muhammad Bakhtawar
**Course:** Saylani Tech Bootcamps — Blockchain 8.0

## Objective

To make a simple escrow contract. The buyer locks ETH in the contract for the seller, and the ETH is released to the seller only when the buyer says so.

## What I made

- Contract: `src/Escrow.sol`
- The buyer deploys the contract, gives the seller address, and sends ETH with it. The ETH stays locked in the contract.
- `release()` sends the locked ETH to the seller. Only the buyer can call it.
- `refund()` sends the ETH back to the buyer, if he does not want to continue. Only the buyer can call it.
- After release or refund, the escrow is completed and cannot be used again.

## How to run

```bash
cd "Assignment 22 Escrow Contract"
forge test
```

## Tests

7 tests, all passing. They check that:

- the deposit, buyer and seller are recorded correctly
- release pays the full amount to the seller
- refund returns the full amount to the buyer
- a person who is not the buyer cannot release or refund
- release cannot be done two times, and refund after release fails
