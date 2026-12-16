# Assignment 20: Chainlink CCIP Token Bridge

**Student:** Muhammad Bakhtawar  
**Course:** Saylani Tech Bootcamps — Blockchain 8.0  
**Assignment list prepared by:** Muhammad Sameer

# Assignment 20 — Chainlink CCIP Token Bridge

## Objective
Send test tokens between two chains using Chainlink's Cross-Chain
Interoperability Protocol (CCIP) and trace one transfer from the source
transaction through the CCIP message ID to the recipient's destination balance.

## Important: local simulation, no real testnet
There is no testnet access or funded key in this environment, so the
Chainlink network itself is simulated locally. **No real transaction hashes
or testnet addresses are claimed.** The sender/receiver contracts are written
against interfaces matching Chainlink's real shapes, so pointing them at real
CCIP routers is a deployment change, not a code rewrite (see below).

## Design
- `src/interfaces/A20CCIPInterfaces.sol` — minimal local copies
  of Chainlink's `Client` library structs (`EVM2AnyMessage`,
  `Any2EVMMessage`, `EVMTokenAmount`, same field names/order) and subsets of
  `IRouterClient` (`ccipSend`, `getFee`, `isChainSupported`) and
  `IAny2EVMMessageReceiver` (`ccipReceive`).
- `A20CCIPSender` (source chain) — production-shaped CCIP sender: builds an
  `EVM2AnyMessage` (receiver = destination receiver, data =
  `abi.encode(recipient)`, one token amount, `feeToken = address(0)` meaning
  "pay fee in native token"), quotes the fee via `router.getFee`, approves the
  router, calls `router.ccipSend{value: fee}`, records the returned
  `messageId`, refunds any excess fee.
- `A20MockCCIPRouter` — **local stand-in for Chainlink's network**. In
  production, the source Router emits an event, Chainlink's Decentralized
  Oracle Network observes it, and minutes later the destination Router calls
  `ccipReceive` on the receiver; token pools burn/lock on source and
  mint/release on destination. This mock collapses both routers + the DON
  into one contract: it pulls and **burns** the source tokens, generates the
  `messageId`, records the message, and delivers synchronously to the
  receiver in the same transaction. Flat mock fee: 0.001 ether.
- `A20CCIPReceiver` (destination chain) — only the router may call
  `ccipReceive`; each `messageId` is processed once; it **mints** the matching
  amount of the destination token to the recipient decoded from the message
  data (in production a CCIP token pool would mint/release instead).
- `A20BridgeToken` — ERC20 with minter/burner roles, deployed once per
  simulated chain (two instances = two chains). Mock chain selectors 1001 /
  2002 are used in tests; these are **not** real CCIP chain selectors.

## Tracing one transfer
1. Source transaction: user approves `A20CCIPSender`, calls
   `sendTokens(recipient, amount)` with the fee. Event:
   `TokensSent(messageId, recipient, amount, fee)`; also stored in
   `sender.sentMessages[messageId]` and `sender.lastMessageId`.
2. CCIP message ID: returned by `ccipSend`; the router records it in
   `router.messages[messageId]` (sender, destination selector, recipient,
   amount, delivered flag) and emits `CCIPMessageSent` /
   `CCIPMessageDelivered`. On a real network you would paste this message ID
   into the CCIP Explorer (ccip.chain.link) to watch the message go from
   "sent" on the source chain to "executed" on the destination chain.
3. Destination: receiver emits `MessageReceived(messageId,
   sourceChainSelector, recipient, amount)`, stores
   `receiver.receivedMessages[messageId]`, and the recipient's destination
   token balance increases by exactly `amount`.

## Going to a real testnet (e.g. Sepolia → Avalanche Fuji)
- Deploy `A20CCIPSender` with the real Chainlink Router address for the
  source testnet (from Chainlink's CCIP directory) and the real destination
  chain selector; deploy `A20CCIPReceiver` with the destination chain's real
  Router address.
- Use a CCIP-supported test token (or register a token pool for your own
  token); the router/pool then handles burn/lock and mint/release.
- Fund the sender with testnet native token (or LINK, by setting `feeToken`
  to the LINK address and approving the router) to pay `getFee`.
- Delivery becomes asynchronous (DON), so the destination balance updates
  minutes later, tracked via the message ID on the CCIP Explorer.

## Files
- `src/interfaces/A20CCIPInterfaces.sol`
- `src/A20CCIPSender.sol`, `A20CCIPReceiver.sol`,
  `A20MockCCIPRouter.sol`, `A20BridgeToken.sol`
- `test/A20CCIPBridgeTest.t.sol`

## How to run
```bash
export PATH="$HOME/.foundry/bin:$PATH"
cd "Assignment 20 Chainlink CCIP Token Bridge"
forge test --match-path "test/*" -vv
```

## What the tests prove (8 tests)
- Send 250: source balance/supply drop by 250 (burned), recipient's
  destination balance rises by 250 (minted).
- Same `messageId` traceable in sender, router and receiver records.
- Fee quoted via `getFee`, collected by the router; excess refunded;
  insufficient fee reverts.
- Only the router can call `ccipReceive` (direct call reverts, nothing minted).
- Unsupported destination chain reverts; repeated sends get distinct IDs.

## Setup

Requires [Foundry](https://book.getfoundry.sh/getting-started/installation).

```bash
forge install foundry-rs/forge-std
forge install OpenZeppelin/openzeppelin-contracts@v5.1.0
forge build
forge test
```
