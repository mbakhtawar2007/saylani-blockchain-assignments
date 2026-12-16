# Assignment 21: Custom Cross-Chain Bridge (Custom CCIP)

**Student:** Muhammad Bakhtawar  
**Course:** Saylani Tech Bootcamps — Blockchain 8.0  
**Assignment list prepared by:** Muhammad Sameer

# Assignment 21 — Custom Cross-Chain Bridge (no Chainlink)

## Objective
Build a testnet-style bridge without Chainlink: burn tokens on the source
chain, have an authorized backend relayer relay the confirmed transfer, and
mint the matching amount on the destination chain. Track transfer IDs so
each transfer is processed exactly once.

## Design
- `A21BridgeToken` — ERC20 with minter/burner roles, deployed on both chains.
  Source bridge gets the burner role; destination bridge gets the minter role.
- `A21SourceBridge.initiateTransfer(recipient, amount)` — pulls the user's
  tokens and **burns** them, assigns a unique
  `transferId = keccak256(bridge, nonce, sender, recipient, amount)`
  (nonce makes repeat transfers distinct), stores the transfer record, and
  emits `TransferInitiated(transferId, sender, recipient, amount, nonce)`.
- `A21DestinationBridge.processTransfer(transferId, recipient, amount)` —
  **only the authorized relayer** may call it. A `processed[transferId]`
  mapping guarantees each transfer is minted **once**; a replay reverts with
  `AlreadyProcessed`. Mints exactly `amount` to `recipient` and emits
  `TransferProcessed`. The owner can rotate the relayer key (`setRelayer`).
- Tests simulate two chains with two token/bridge pairs in one EVM; the
  relayer is an EOA in tests.

## Backend relayer (off-chain part)
1. The backend subscribes to `TransferInitiated` events on the source chain
   (e.g. via an RPC provider's log subscription / polling `eth_getLogs`).
2. It waits for a safe number of block confirmations so the burn cannot be
   undone by a chain reorganization.
3. It then submits `processTransfer(transferId, recipient, amount)` on the
   destination chain from the relayer wallet, paying destination gas.
4. It records the transferId as relayed in its database; even if it retries
   (crash, timeout), the on-chain `processed` mapping makes a second mint
   impossible.

## Security assumptions (read this)
- **The relayer is fully trusted.** The destination bridge does not verify
  any proof of the source-chain burn — it trusts the relayer's call. A
  compromised relayer key can mint unbacked tokens; a relayer that goes
  offline halts the bridge (burned funds wait until it returns).
- Mitigations used here: only-relayer access control, replay protection,
  owner-rotatable relayer key. Production bridges reduce this trust with
  multisig/threshold relayers, light-client or ZK proofs of source-chain
  state, or networks like Chainlink CCIP (Assignment 20).

## Files
- `src/A21BridgeToken.sol`
- `src/A21SourceBridge.sol`, `src/A21DestinationBridge.sol`
- `test/A21CustomBridgeTest.t.sol`

## How to run
```bash
export PATH="$HOME/.foundry/bin:$PATH"
cd "Assignment 21 Custom Cross-Chain Bridge"
forge test --match-path "test/*" -vv
```

## What the tests prove (7 tests)
- Full flow: burn 250 on source → relayer processes → recipient +250 on
  destination; burned amount equals minted amount.
- Replay of the same transferId reverts; minted only once.
- Non-relayer processing reverts and mints nothing.
- Identical repeat transfers get distinct transferIds and both process.
- Source transfer record stored; zero amount/recipient revert on both sides.
- Relayer rotation: old relayer loses access, new relayer can process.

## Setup

Requires [Foundry](https://book.getfoundry.sh/getting-started/installation).

```bash
forge install foundry-rs/forge-std
forge install OpenZeppelin/openzeppelin-contracts@v5.1.0
forge build
forge test
```
