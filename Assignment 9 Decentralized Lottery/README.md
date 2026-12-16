# Assignment 9: Decentralized Lottery

**Student:** Muhammad Bakhtawar
**Course:** Saylani Tech Bootcamps — Blockchain 8.0

## Objective

To make a lottery where players pay an entry fee, and after some time one winner is picked and gets all the money in the pot.

## What I made

- Contract: `src/DecentralizedLottery09.sol`
- `enterLottery()` takes the entry fee from a player and adds it to the pot.
- `checkUpkeep()` and `performUpkeep()` start picking the winner after the time interval.
- A random number decides the winner, and the winner receives the full pot.
- Note: the random number service and the entry token use local mocks for learning, not a real testnet deployment.

## How to run

```bash
cd "Assignment 9 Decentralized Lottery"
forge test
```

## Tests

6 tests, all passing. They check that:

- entering pulls the fee into the pot
- the winner is not picked before the time interval
- the winner receives the pot and a new round opens
- only the random number service can give the result
