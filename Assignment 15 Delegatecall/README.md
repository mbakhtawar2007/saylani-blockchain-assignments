# Assignment 15: Delegatecall

**Student:** Muhammad Bakhtawar  
**Course:** Saylani Tech Bootcamps — Blockchain 8.0  
**Assignment list prepared by:** Muhammad Sameer

# Assignment 15 — `delegatecall()`

## Objective
Have contract A run code from contract B using matching storage layouts,
compare both contracts' stored values, and record which address the
delegated code sees as `msg.sender`.

## Design
- **`DelegateLogicB15` (contract B, the logic)** — `setNumber(uint256)`
  writes `number`, `lastSender = msg.sender` and
  `contextAddress = address(this)`, and returns the new number. Its
  constructor sets `number = 111` so tests can prove B is untouched.
  `setNumberOrRevert()` always reverts, for the failure path.
- **`DelegateCallerA15` (contract A, the caller)** — holds the logic
  address and executes `logic.delegatecall(data)`, decoding the returned
  value on success and reporting failure through the success flag (like
  `call()`, a revert in the delegated code does not revert A).

`delegatecall` runs **B's code in A's context**:
- storage reads/writes hit **A's** slots, so A's `number` changes and B's
  does not;
- `msg.sender` is preserved — the delegated code sees the **original
  caller** (the user), not A (this is the opposite of plain `call()`,
  Assignment 14);
- `address(this)` inside the delegated code is **A**.

## Storage layout (must match — this is the whole point)
Both contracts declare the same variables in the same order, so B's code
writes the slots A expects:

| Slot | `DelegateLogicB15` | `DelegateCallerA15` |
|---|---|---|
| 0 | `number` | `number` |
| 1 | `lastSender` | `lastSender` |
| 2 | `contextAddress` | `contextAddress` |
| 3 | — | `logic` (A-only, after the shared layout) |

If the layouts did not match, B's writes would silently corrupt unrelated
variables in A — the classic delegatecall footgun, and the reason proxy
patterns (Assignment 16) are so careful about layout.

## Files
- `src/DelegateCallerA15.sol`
- `src/DelegateLogicB15.sol`
- `test/Assignment15Delegatecall.t.sol`

## How to run
```bash
export PATH="$HOME/.foundry/bin:$PATH"
cd "Assignment 15 Delegatecall"
forge test --match-path "test/*" -vv
```

## What the tests prove
1. `test_DelegatecallWritesToAStorage` — A's `number` becomes 777 and A
   decodes the returned value.
2. `test_DelegatecallLeavesBStorageUntouched` — B's `number` stays 111,
   `lastSender`/`contextAddress` stay zero.
3. `test_DelegatecallPreservesOriginalMsgSender` — delegated code recorded
   the user (original caller) as `msg.sender`, and A as `address(this)`.
4. `test_StorageSlotsAfterDelegatecall` — all three facts verified at the
   raw slot level with `vm.load` on both contracts.
5. `test_DirectCallToBWritesB` — contrast: calling B directly writes B's
   storage, with B as `address(this)`.
6. `test_RevertingDelegatecallReturnsFalse` — a revert in delegated code
   surfaces as `success == false` with B's error data; A's storage is
   unchanged.

## Setup

Requires [Foundry](https://book.getfoundry.sh/getting-started/installation).

```bash
forge install foundry-rs/forge-std
forge install OpenZeppelin/openzeppelin-contracts@v5.1.0
forge build
forge test
```
