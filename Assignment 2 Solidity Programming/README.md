# Assignment 2: Solidity Programming

**Student:** Muhammad Bakhtawar  
**Course:** Saylani Tech Bootcamps — Blockchain 8.0  
**Assignment list prepared by:** Muhammad Sameer

# Assignment 2 — Solidity Programming

## Objective

Write a contract that stores a value, lets a user update it, and emits an event
when it changes. Use it to explain the difference between reading state and
sending a transaction.

## Design

`A02ValueStorage` holds one `uint256` in private storage:

- The constructor sets the initial value at deployment.
- `getValue()` is a **`view`** function. Reading state this way is done with an
  off-chain `eth_call` against a node's copy of the chain: it needs no
  signature, is not recorded in a block, costs no gas, and cannot change
  anything. You can call it a million times and the stored value is untouched.
- `setValue(uint256)` is a **state-changing** function. Calling it means
  sending a signed **transaction**: it is broadcast, included in a block,
  executed by every node, costs gas, and permanently changes the stored value
  for everyone. This is the fundamental split in Ethereum — *reads are free
  and local; writes are transactions and global.*
- Every update emits `ValueChanged(updater, oldValue, newValue)`. Events are
  cheap, append-only logs stored with the transaction receipt. Contracts cannot
  read events, but wallets, explorers and indexers use them to follow what
  happened without re-reading storage. The `updater` is `indexed`, so logs can
  be filtered by who made the change.

Anyone may update the value — this assignment is about the read/write
mechanics, not access control (that arrives in Assignment 3 with `onlyOwner`).

## Files

- `src/A02ValueStorage.sol` — the contract.
- `test/A02ValueStorage.t.sol` — Foundry tests.

## How to run

```bash
export PATH="$HOME/.foundry/bin:$PATH"
cd "Assignment 2 Solidity Programming"
forge test --match-path 'test/*.t.sol' -vv
```

## What the tests prove

- The constructor's initial value (42) is stored and readable.
- A user can update the value, and a second user can update it again.
- Each update emits `ValueChanged` with the correct updater, old and new
  values (checked with `vm.expectEmit`).
- Reading repeatedly returns the same value and changes nothing.
- A fuzz test sets 256 random values and reads each one back, proving
  set-then-get round-trips for any `uint256`.

## Setup

Requires [Foundry](https://book.getfoundry.sh/getting-started/installation).

```bash
forge install foundry-rs/forge-std
forge install OpenZeppelin/openzeppelin-contracts@v5.1.0
forge build
forge test
```
