# Assignment 15: Delegatecall

**Student:** Muhammad Bakhtawar
**Course:** Saylani Tech Bootcamps — Blockchain 8.0

## Objective

To understand `delegatecall`: contract A runs contract B's code, but the changes are saved in A, not in B.

## What I made

- Contracts: `src/DelegateCallerA15.sol` (contract A) and `src/DelegateLogicB15.sol` (contract B).
- `delegateSetNumber()` in A runs B's `setNumber()` code using `delegatecall`.
- The number is saved in A's storage, and B's own storage does not change.
- The original sender stays the same inside the call.

## How to run

```bash
cd "Assignment 15 Delegatecall"
forge test
```

## Tests

6 tests, all passing. They check that:

- delegatecall writes the number in A
- B's storage stays unchanged
- the original sender is preserved
- calling B directly writes in B instead
