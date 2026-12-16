# Assignment 14: Low-Level call()

**Student:** Muhammad Bakhtawar
**Course:** Saylani Tech Bootcamps — Blockchain 8.0

## Objective

To call a function of another contract using the low-level `call()`, instead of calling it in the normal way.

## What I made

- Contracts: `src/CallerA14.sol` (contract A) and `src/CallTargetB14.sol` (contract B).
- `callSetValue()` in A uses `call()` to run `setValue()` in B.
- A checks if the call succeeded and reads the value B returns.
- If B's function fails, `call()` returns false and A handles it without failing itself.

## How to run

```bash
cd "Assignment 14 Low-Level Call"
forge test
```

## Tests

5 tests, all passing. They check that:

- the call updates B and returns the new value
- inside B, the sender is contract A
- a failing function in B returns false and A handles it
- a general call by function name also works
