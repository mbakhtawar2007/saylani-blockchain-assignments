# Assignment 2: Solidity Programming

**Student:** Muhammad Bakhtawar
**Course:** Saylani Tech Bootcamps — Blockchain 8.0

## Objective

To practice basic Solidity: storing a value in a contract and reading it back.

## What I made

- Contract: `src/A02ValueStorage.sol`
- `setValue()` saves a new number in the contract.
- `getValue()` returns the saved number.
- When the value changes, the contract emits an event.

## How to run

```bash
cd "Assignment 2 Solidity Programming"
forge test
```

## Tests

6 tests, all passing. They check that:

- the starting value is saved correctly
- a user can update the value
- the event is emitted when the value changes
- reading the value does not change anything
