# Assignment 3: Fund Me

**Student:** Muhammad Bakhtawar
**Course:** Saylani Tech Bootcamps — Blockchain 8.0

## Objective

To make a contract where people can send ETH as a contribution, and only the owner can take it out.

## What I made

- Contract: `src/A03FundMe.sol`
- `fund()` accepts ETH and records how much each person sent.
- Sending ETH directly to the contract also counts as a contribution.
- `withdraw()` lets only the owner take all the ETH out, and the records start again from zero.

## How to run

```bash
cd "Assignment 3 Fund Me"
forge test
```

## Tests

9 tests, all passing. They check that:

- each person's contribution is recorded
- sending ETH with zero value fails
- a person who is not the owner cannot withdraw
- the owner withdraws everything and the records reset
