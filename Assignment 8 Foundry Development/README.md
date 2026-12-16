# Assignment 8: Foundry Setup

**Student:** Muhammad Bakhtawar  
**Course:** Saylani Tech Bootcamps — Blockchain 8.0  
**Assignment list prepared by:** Muhammad Sameer

# Assignment 8 — Foundry development, testing, and deployment

## Objective

Use Forge to build a contract and test a successful call and a call that
should revert. Deploy it locally with Anvil, read its state with Cast, then
run the same deployment script on a testnet.

## Design

`Counter08` is a deliberately small contract: `increment()` /
`incrementBy(amount)` are successful state-changing calls, while
`decrement()` at zero and `incrementBy(0)` revert with custom errors. The
deployment script is env-driven (`PRIVATE_KEY`, optional `INITIAL_COUNT`),
so local Anvil and a testnet differ only in RPC URL and key.

## Files

- `src/Counter08.sol` — example contract.
- `test/Counter08.t.sol` — Forge tests (success + revert paths).
- `script/DeployCounter.s.sol` — deployment script.

## How to run

```bash
export PATH="$HOME/.foundry/bin:$PATH"
cd "Assignment 8 Foundry Development"
forge build
forge test --match-path 'test/*.t.sol' -vv

# Terminal 1: local chain
anvil --port 8546

# Terminal 2: deploy + interact (local Anvil only)
export RPC=http://127.0.0.1:8546
export PRIVATE_KEY=<anvil account #0 test key printed by anvil>
forge script script/DeployCounter.s.sol:DeployCounter08 \
  --rpc-url $RPC --broadcast -vv
cast call <DEPLOYED_ADDRESS> "count()(uint256)" --rpc-url $RPC
cast send <DEPLOYED_ADDRESS> "increment()" --rpc-url $RPC --private-key $PRIVATE_KEY
cast call <DEPLOYED_ADDRESS> "count()(uint256)" --rpc-url $RPC
```

### Testnet (same script, placeholders only)

No testnet deployment was performed for this assignment, so there are no
testnet addresses or transaction hashes to report. To run it on a testnet
(e.g. Sepolia), supply your own testnet RPC URL and a **testnet-only** key
via environment variables — never commit a real key:

```bash
export RPC=<YOUR_TESTNET_RPC_URL>
export PRIVATE_KEY=<YOUR_TESTNET_ONLY_PRIVATE_KEY>
forge script script/DeployCounter.s.sol:DeployCounter08 \
  --rpc-url $RPC --broadcast -vv
cast call <DEPLOYED_ADDRESS> "count()(uint256)" --rpc-url $RPC
```

## Real local Anvil run (evidence)

The following is real output from a local Anvil run (chain ID 31337) on
this machine — local only, not a testnet:

```text
Script ran successfully.
== Return ==
counter: contract Counter08 0x5FbDB2315678afecb367f032d93F642f64180aa3
== Logs ==
  Counter08 deployed at: 0x5FbDB2315678afecb367f032d93F642f64180aa3
  Initial count: 0
Chain 31337
ONCHAIN EXECUTION COMPLETE & SUCCESSFUL.

$ cast call 0x5FbDB2315678afecb367f032d93F642f64180aa3 "count()(uint256)" --rpc-url http://127.0.0.1:8546
0

$ cast send 0x5FbDB2315678afecb367f032d93F642f64180aa3 "increment()" --rpc-url http://127.0.0.1:8546 --private-key <anvil test key>
status               1 (success)
transactionHash      0xc2f15ff569baf5cc87a8422368c5e628045e0c39b92c7e19c89943cc3aef2197
blockNumber          2
gasUsed              44609

$ cast call 0x5FbDB2315678afecb367f032d93F642f64180aa3 "count()(uint256)" --rpc-url http://127.0.0.1:8546
1

$ cast send ... "decrement()"   # succeeds, count back to 0
status               1 (success)
transactionHash      0x3c26c2905466d01f7abb8856f658751bbf9511bdd1812a679226354989a95f69

$ cast send ... "decrement()"   # second time: must revert
Error: Failed to estimate gas: server returned an error response: error code 3:
execution reverted: custom error 0xc89c3a95, data: "0xc89c3a95"
```

(`0xc89c3a95` is the selector of `Counter08__CannotDecrementBelowZero()`.)

## What the tests prove

4 tests, all passing:

- `test_IncrementSucceeds` — successful call updates state and emits
  `CountChanged`.
- `test_DecrementAtZeroReverts` — reverting call (`decrement` at zero).
- `test_IncrementByZeroReverts` — reverting call (zero increment).
- `test_DecrementAfterIncrement` — increment then decrement returns to 0.

## Setup

Requires [Foundry](https://book.getfoundry.sh/getting-started/installation).

```bash
forge install foundry-rs/forge-std
forge install OpenZeppelin/openzeppelin-contracts@v5.1.0
forge build
forge test
```
