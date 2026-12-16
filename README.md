# Blockchain & Smart Contract Development — Assignments

**Student:** Muhammad Bakhtawar
**Course:** Saylani Tech Bootcamps — Blockchain 8.0

All 22 assignments are in this one repository, with a separate folder for
each assignment. Each folder has its own README, contract code in `src/`,
and tests in `test/`. Assignment 1 is theory only.

## Assignments

| Folder | What it is |
| --- | --- |
| Assignment 1 Blockchain Fundamentals | Basic blockchain theory notes |
| Assignment 2 Solidity Programming | A contract that stores one value |
| Assignment 3 Fund Me | People send ETH, owner withdraws it |
| Assignment 4 ERC-20 Token | A simple fungible token |
| Assignment 5 ERC-721 NFT | Minting and transferring NFTs |
| Assignment 6 NFT Marketplace | Buy an NFT by paying tokens |
| Assignment 7 Factory Contract | One contract that creates other contracts |
| Assignment 8 Foundry Development | Using Forge, Anvil and Cast with a counter |
| Assignment 9 Decentralized Lottery | Players enter, one winner gets the pot |
| Assignment 10 Multisignature Wallet | A wallet that needs 2 of 3 owners to approve |
| Assignment 11 EIP-191 Signed Data | Checking a signed message |
| Assignment 12 EIP-712 Typed Data | Checking a signed payment message |
| Assignment 13 EIP-3009 Transfer With Authorization | Token transfer using a signed permission |
| Assignment 14 Low-Level Call | One contract calling another with `call()` |
| Assignment 15 Delegatecall | Running another contract's code in my contract |
| Assignment 16 UUPS Proxy | Upgrading a contract through a proxy |
| Assignment 17 Wrapped Ethereum | ETH changed into an ERC-20 token and back |
| Assignment 18 Collateral-Backed Stable Coin | Minting a stable coin against collateral |
| Assignment 19 Custom Stable Coin UUPS | Stable coin with an upgrade and a $1 mint fee |
| Assignment 20 Chainlink CCIP Token Bridge | Sending tokens to another chain with CCIP |
| Assignment 21 Custom Cross-Chain Bridge | My own simple bridge between two chains |
| Assignment 22 Escrow Contract | Buyer locks ETH, releases it to the seller |

## How to run the tests

Go into any assignment folder and run the tests:

```bash
cd "Assignment 3 Fund Me"
forge test
```

There are 134 tests in total across Assignments 2 to 22, and all of them pass.
