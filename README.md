# Blockchain & Smart Contract Development — Assignments

**Student:** Muhammad Bakhtawar
**Course:** Saylani Tech Bootcamps — Blockchain 8.0
**Assignment list prepared by:** Muhammad Sameer

All 21 assignments from the assignment list are in this one repository,
with a separate top-level folder for each assignment. Each assignment folder
is an independent Foundry project (its own `foundry.toml`, `src/`, `test/`,
and a `README.md` write-up with the objective, design, how to run, and what
the tests prove), except Assignment 1, which is theory only.
There is no root `foundry.toml`; run commands inside an assignment folder.

**Tests: 127 in total across Assignments 2–21** (solc 0.8.26).

## Assignments

| # | Assignment | Tests |
|---|------------|-------|
| 1 | [Assignment 1 Blockchain Fundamentals](Assignment%201%20Blockchain%20Fundamentals) | — (theory) |
| 2 | [Assignment 2 Solidity Programming](Assignment%202%20Solidity%20Programming) | 6 |
| 3 | [Assignment 3 Fund Me](Assignment%203%20Fund%20Me) | 9 |
| 4 | [Assignment 4 ERC-20 Token](Assignment%204%20ERC-20%20Token) | 7 |
| 5 | [Assignment 5 ERC-721 NFT](Assignment%205%20ERC-721%20NFT) | 5 |
| 6 | [Assignment 6 NFT Marketplace](Assignment%206%20NFT%20Marketplace) | 6 |
| 7 | [Assignment 7 Factory Contract](Assignment%207%20Factory%20Contract) | 5 |
| 8 | [Assignment 8 Foundry Development](Assignment%208%20Foundry%20Development) | 4 |
| 9 | [Assignment 9 Decentralized Lottery](Assignment%209%20Decentralized%20Lottery) | 6 |
| 10 | [Assignment 10 Multisignature Wallet](Assignment%2010%20Multisignature%20Wallet) | 5 |
| 11 | [Assignment 11 EIP-191 Signed Data](Assignment%2011%20EIP-191%20Signed%20Data) | 4 |
| 12 | [Assignment 12 EIP-712 Typed Data](Assignment%2012%20EIP-712%20Typed%20Data) | 5 |
| 13 | [Assignment 13 EIP-3009 Transfer With Authorization](Assignment%2013%20EIP-3009%20Transfer%20With%20Authorization) | 6 |
| 14 | [Assignment 14 Low-Level Call](Assignment%2014%20Low-Level%20Call) | 5 |
| 15 | [Assignment 15 Delegatecall](Assignment%2015%20Delegatecall) | 6 |
| 16 | [Assignment 16 UUPS Proxy](Assignment%2016%20UUPS%20Proxy) | 6 |
| 17 | [Assignment 17 Wrapped Ethereum](Assignment%2017%20Wrapped%20Ethereum) | 9 |
| 18 | [Assignment 18 Collateral-Backed Stable Coin](Assignment%2018%20Collateral-Backed%20Stable%20Coin) | 10 |
| 19 | [Assignment 19 Custom Stable Coin UUPS](Assignment%2019%20Custom%20Stable%20Coin%20UUPS) | 8 |
| 20 | [Assignment 20 Chainlink CCIP Token Bridge](Assignment%2020%20Chainlink%20CCIP%20Token%20Bridge) | 8 |
| 21 | [Assignment 21 Custom Cross-Chain Bridge](Assignment%2021%20Custom%20Cross-Chain%20Bridge) | 7 |

## Portal mapping

The Saylani Bootcamp portal lists 17 of these as separate submissions.
Each portal entry uses this repository's URL, with the description pointing
to the exact assignment folder:

| Portal entry | Folder in this repo |
|--------------|---------------------|
| Fund Me | [Assignment 3 Fund Me](Assignment%203%20Fund%20Me) |
| ERC-20 Token | [Assignment 4 ERC-20 Token](Assignment%204%20ERC-20%20Token) |
| ERC-721 NFT | [Assignment 5 ERC-721 NFT](Assignment%205%20ERC-721%20NFT) |
| Foundry Setup | [Assignment 8 Foundry Development](Assignment%208%20Foundry%20Development) |
| Testing | [Assignment 8 Foundry Development](Assignment%208%20Foundry%20Development) — there is no separate Testing folder; Assignment 8 covers Foundry testing (success + revert paths, local Anvil deployment, Cast state reads), and every assignment folder has its own Foundry test suite under `test/` (127 tests in total) |
| MultiSigWallet | [Assignment 10 Multisignature Wallet](Assignment%2010%20Multisignature%20Wallet) |
| EIP-191 | [Assignment 11 EIP-191 Signed Data](Assignment%2011%20EIP-191%20Signed%20Data) |
| EIP-712 | [Assignment 12 EIP-712 Typed Data](Assignment%2012%20EIP-712%20Typed%20Data) |
| EIP-3009 | [Assignment 13 EIP-3009 Transfer With Authorization](Assignment%2013%20EIP-3009%20Transfer%20With%20Authorization) |
| Low level call | [Assignment 14 Low-Level Call](Assignment%2014%20Low-Level%20Call) |
| Delegated Call | [Assignment 15 Delegatecall](Assignment%2015%20Delegatecall) |
| UUPS Proxy | [Assignment 16 UUPS Proxy](Assignment%2016%20UUPS%20Proxy) |
| Wrapped Ethereum | [Assignment 17 Wrapped Ethereum](Assignment%2017%20Wrapped%20Ethereum) |
| Stable Coin | [Assignment 18 Collateral-Backed Stable Coin](Assignment%2018%20Collateral-Backed%20Stable%20Coin) |
| Custom Stable Coin UUPS | [Assignment 19 Custom Stable Coin UUPS](Assignment%2019%20Custom%20Stable%20Coin%20UUPS) |
| Chain Link CCIP | [Assignment 20 Chainlink CCIP Token Bridge](Assignment%2020%20Chainlink%20CCIP%20Token%20Bridge) |
| Custom CCIP | [Assignment 21 Custom Cross-Chain Bridge](Assignment%2021%20Custom%20Cross-Chain%20Bridge) |

Assignments 1, 2, 6, 7 and 9 are completed here as well even though the
portal has no separate entry for them.

## Setup (per assignment folder)

Requires [Foundry](https://book.getfoundry.sh/getting-started/installation).
From the repository root, enter the assignment folder you want to run
(quote the folder name — it contains spaces), install dependencies there,
then build and test:

```bash
cd "Assignment 3 Fund Me"
forge install foundry-rs/forge-std
forge install OpenZeppelin/openzeppelin-contracts@v5.1.0
forge build
forge test
```

Dependencies used while developing: forge-std @ `429be6e`,
OpenZeppelin Contracts `v5.1.0`, solc `0.8.26` (pinned in each folder's
`foundry.toml`).

## Notes on mocks and testnets

- Chainlink pieces (Automation, VRF, price feeds, CCIP router) and test
  USDC/WETH are **local mocks** behind interfaces that match the real
  Chainlink signatures, so the logic is fully tested without testnet funds.
  Each affected assignment README explains exactly how the same contracts
  connect to the real testnet services.
- Assignment 8 includes a real local Anvil deployment + Cast interaction
  transcript (labelled local) and the exact commands to run the same
  deployment script on a testnet with your own RPC URL and key.
- No real private keys, mainnet deployments, or invented transaction
  hashes are included anywhere in this repository.
