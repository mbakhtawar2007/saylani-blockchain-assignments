# Blockchain & Smart Contract Development — Assignments

**Student:** Muhammad Bakhtawar
**Course:** Saylani Tech Bootcamps — Blockchain 8.0
**Assignment list prepared by:** Muhammad Sameer

All 21 assignments from the assignment list, implemented as one Foundry
project. Every assignment has its contracts in `src/assignmentXX/`, Foundry
tests in `test/assignmentXX/`, and a write-up in `docs/assignmentXX-*.md`
(objective, design, how to run, and what the tests prove).

**Test result: 127 tests, all passing** (`forge test`, solc 0.8.26).

## Assignments

| # | Assignment | Code | Write-up |
|---|------------|------|----------|
| 1 | Blockchain fundamentals | — (theory) | [docs](docs/assignment01-fundamentals.md) |
| 2 | Solidity programming | `src/assignment02/` | [docs](docs/assignment02-solidity-programming.md) |
| 3 | Fund Me contract | `src/assignment03/` | [docs](docs/assignment03-fund-me.md) |
| 4 | ERC-20 token | `src/assignment04/` | [docs](docs/assignment04-erc20-token.md) |
| 5 | ERC-721 NFT | `src/assignment05/` | [docs](docs/assignment05-erc721-nft.md) |
| 6 | NFT marketplace | `src/assignment06/` | [docs](docs/assignment06-nft-marketplace.md) |
| 7 | Factory contract | `src/assignment07/` | [docs](docs/assignment07-factory.md) |
| 8 | Foundry development, testing & deployment | `src/assignment08/`, `script/assignment08/` | [docs](docs/assignment08-foundry.md) |
| 9 | Decentralized lottery (Chainlink Automation + VRF) | `src/assignment09/` | [docs](docs/assignment09-decentralized-lottery.md) |
| 10 | Multisignature wallet (2-of-3) | `src/assignment10/` | [docs](docs/assignment10-multisig-wallet.md) |
| 11 | EIP-191 — signed data | `src/assignment11/` | [docs](docs/assignment11-eip191-signed-data.md) |
| 12 | EIP-712 — typed structured data | `src/assignment12/` | [docs](docs/assignment12-eip712-typed-data.md) |
| 13 | EIP-3009 — transfer with authorization | `src/assignment13/` | [docs](docs/assignment13-eip3009-transfer-with-authorization.md) |
| 14 | Low-level `call()` | `src/assignment14/` | [docs](docs/assignment14-low-level-call.md) |
| 15 | `delegatecall()` | `src/assignment15/` | [docs](docs/assignment15-delegatecall.md) |
| 16 | UUPS upgradeable proxy | `src/assignment16/` | [docs](docs/assignment16-uups-proxy.md) |
| 17 | Wrapped Ethereum (WETH) | `src/assignment17/` | [docs](docs/assignment17-weth.md) |
| 18 | Collateral-backed stablecoin | `src/assignment18/` | [docs](docs/assignment18-collateral-backed-stablecoin.md) |
| 19 | $1 stablecoin-minting fee + UUPS upgrade | `src/assignment19/` | [docs](docs/assignment19-stablecoin-minting-fee-uups-upgrade.md) |
| 20 | Chainlink CCIP token bridge | `src/assignment20/` | [docs](docs/assignment20-chainlink-ccip-token-bridge.md) |
| 21 | Custom cross-chain bridge | `src/assignment21/` | [docs](docs/assignment21-custom-cross-chain-bridge.md) |

## Portal mapping

The Saylani Bootcamp portal lists 17 of these as separate submissions:
Fund Me (3), ERC-20 Token (4), ERC-721 NFT (5), Foundry Setup (8),
Testing (8 — the test suites), MultiSigWallet (10), EIP-191 (11),
EIP-712 (12), EIP-3009 (13), Low level call (14), Delegated Call (15),
UUPS Proxy (16), Wrapped Ethereum (17), Stable Coin (18),
Custom Stable Coin UUPS (19), Chain Link CCIP (20), Custom CCIP (21).
Assignments 1, 2, 6, 7 and 9 are completed here as well even though the
portal has no separate entry for them.

## Setup

Requires [Foundry](https://book.getfoundry.sh/getting-started/installation).

```bash
forge install foundry-rs/forge-std
forge install OpenZeppelin/openzeppelin-contracts@v5.1.0
forge build
forge test
```

Dependencies used while developing: forge-std @ `429be6e`,
OpenZeppelin Contracts `v5.1.0`, solc `0.8.26` (pinned in `foundry.toml`).

Run one assignment's tests, for example:

```bash
forge test --match-path 'test/assignment03/*.t.sol' -vv
```

## Notes on mocks and testnets

- Chainlink pieces (Automation, VRF, price feeds, CCIP router) and test
  USDC/WETH are **local mocks** behind interfaces that match the real
  Chainlink signatures, so the logic is fully tested without testnet funds.
  Each affected write-up explains exactly how the same contracts connect to
  the real testnet services.
- Assignment 8 includes a real local Anvil deployment + Cast interaction
  transcript (labelled local) and the exact commands to run the same
  deployment script on a testnet with your own RPC URL and key.
- No real private keys, mainnet deployments, or invented transaction
  hashes are included anywhere in this repository.
