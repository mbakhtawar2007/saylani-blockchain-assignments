# Assignment 14: Low-Level call()

**Student:** Muhammad Bakhtawar  
**Course:** Saylani Tech Bootcamps — Blockchain 8.0  
**Assignment list prepared by:** Muhammad Sameer

# Assignment 14 — Low-level `call()`

## Objective
Have contract A call a function on contract B using the low-level `call()`
primitive, check the success flag, read the returned data, and inspect B's
storage to see where the update happened.

## Design
- **`CallTargetB14` (contract B, the callee)** — stores `storedValue`,
  `lastCaller` and `updateCount`. `setValue(uint256)` updates them and
  returns the new value. `setValueOrRevert(uint256)` always reverts with the
  custom error `AlwaysReverts`, to exercise the failure path.
- **`CallerA14` (contract A, the caller)** — never calls B through a typed
  interface. It builds calldata with `abi.encodeCall` (or accepts raw
  calldata in `callFunction`), executes `target.call(data)`, records
  `lastCallSuccess` / `lastReturnData`, emits `CallSucceeded`/`CallFailed`,
  and `abi.decode`s the returned `uint256` on success.

Key semantics shown:
- `call()` does **not** bubble up a revert from B. It returns
  `success == false` plus the revert data, and A keeps running — A decides
  how to handle the failure.
- Inside B, `msg.sender` is **contract A**, not the account that called A.
- Return data arrives as raw `bytes`; A must `abi.decode` it itself.

## Storage layout of B (inspected in tests with `vm.load`)
| Slot | Variable |
|---|---|
| 0 | `storedValue` (uint256) |
| 1 | `lastCaller` (address) |
| 2 | `updateCount` (uint256) |

## Files
- `src/CallerA14.sol`
- `src/CallTargetB14.sol`
- `test/Assignment14Call.t.sol`

## How to run
```bash
export PATH="$HOME/.foundry/bin:$PATH"
cd "Assignment 14 Low-Level Call"
forge test --match-path "test/*" -vv
```

## What the tests prove
1. `test_CallUpdatesBAndReturnsValue` — a successful call updates B's
   `storedValue` and A decodes B's returned value (42).
2. `test_MsgSenderInsideBIsA` — B records A as `msg.sender`, not the user.
3. `test_StorageSlotsInB` — raw slots 0/1/2 of B hold value / A / count
   after the call, i.e. the update landed in B's storage.
4. `test_RevertingCallReturnsFalseAndAHandlesIt` — calling the reverting
   function returns `success == false`, A does not revert, B's storage is
   unchanged, and the return data is exactly B's `AlwaysReverts(555)` error.
5. `test_GenericCallFunction` — hand-encoded calldata via
   `abi.encodeWithSignature` works the same way.

## Setup

Requires [Foundry](https://book.getfoundry.sh/getting-started/installation).

```bash
forge install foundry-rs/forge-std
forge install OpenZeppelin/openzeppelin-contracts@v5.1.0
forge build
forge test
```
