# Assignment 9: Decentralized Lottery

**Student:** Muhammad Bakhtawar  
**Course:** Saylani Tech Bootcamps — Blockchain 8.0  
**Assignment list prepared by:** Muhammad Sameer

# Assignment 9 — Decentralized lottery

## Objective

Build a lottery that accepts entry fees in test USDC. Use Chainlink
Automation to start the draw when the entry period ends and Chainlink VRF
to select a winner. Check the payout and open the next round.

## Design

- Players call `enterLottery()`, which pulls `entryFee` of (mock) USDC via
  `transferFrom` — the player must `approve` the lottery first.
- `checkUpkeep` (Chainlink Automation) returns true only when the entry
  period (`interval`) has ended, the lottery is `OPEN`, at least one player
  entered, and the pot is non-empty.
- `performUpkeep` flips the state to `CALCULATING` (entries are rejected
  while calculating) and requests one random word from the VRF coordinator.
- `rawFulfillRandomWords` (callable only by the coordinator) picks
  `players[word % players.length]`, pays the winner the entire pot, resets
  the player list, restarts the timer, increments the round, and reopens
  entries for the next round.

The Chainlink interfaces in `ChainlinkInterfaces09.sol` use the real
Automation and VRF v2 function signatures, so on a testnet the contract can
be pointed at the real Chainlink coordinator (with a funded VRF
subscription) and registered with Chainlink Automation without code
changes. For unit tests, two clearly labelled mocks stand in:

- `MockUSDC09` — **mock** test USDC (6 decimals, permissionless mint; not
  real USDC).
- `MockVRFCoordinator09` — **mock** VRF coordinator. It produces no
  verifiable randomness; tests fulfill requests with a chosen word to check
  the payout logic deterministically.

No testnet deployment was performed, so no testnet addresses/hashes exist.

## Files

- `src/DecentralizedLottery09.sol` — the lottery.
- `src/ChainlinkInterfaces09.sol` — minimal real-signature
  Chainlink Automation / VRF v2 interfaces.
- `src/MockUSDC09.sol` — mock test USDC.
- `src/MockVRFCoordinator09.sol` — mock VRF coordinator.
- `test/DecentralizedLottery09.t.sol` — tests.

## How to run

```bash
export PATH="$HOME/.foundry/bin:$PATH"
cd "Assignment 9 Decentralized Lottery"
forge test --match-path 'test/*.t.sol' -vv
```

## What the tests prove

6 tests, all passing:

- `test_EntryPullsFeeIntoPot` — entry fee moves into the pot, player recorded.
- `test_CheckUpkeepFalseBeforeInterval` — upkeep is false before the entry
  period ends (including 1 second before) and true exactly at the end.
- `test_PerformUpkeepRevertsBeforeInterval` — draw cannot start early.
- `test_PerformUpkeepRequestsRandomnessAndClosesEntries` — `performUpkeep`
  emits `RequestedWinner`, state becomes `CALCULATING`, and new entries
  revert while calculating.
- `test_FulfillmentPaysWinnerPotAndOpensNextRound` — with 3 players and
  word `4`, index `4 % 3 = 1` (bob) receives the whole pot; players reset,
  round increments to 2, state is `OPEN`, timer restarted, new entries work.
- `test_OnlyCoordinatorCanFulfill` — a non-coordinator cannot fake the VRF
  callback.

## Setup

Requires [Foundry](https://book.getfoundry.sh/getting-started/installation).

```bash
forge install foundry-rs/forge-std
forge install OpenZeppelin/openzeppelin-contracts@v5.1.0
forge build
forge test
```
