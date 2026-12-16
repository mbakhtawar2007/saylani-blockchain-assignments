# Assignment 13: EIP-3009 Transfer With Authorization

**Student:** Muhammad Bakhtawar  
**Course:** Saylani Tech Bootcamps — Blockchain 8.0  
**Assignment list prepared by:** Muhammad Sameer

# Assignment 13 — EIP-3009 transfer with authorization

## Objective

Have a token holder sign a transfer with a recipient, amount, validity
window, and unique nonce. Use a second wallet to submit it and pay gas.
Confirm that the authorization works only once.

## Design

`AuthorizationToken13` is an ERC-20 (6 decimals, like USDC — the token
EIP-3009 was designed for) with an EIP-712 domain. The holder signs, off
chain and gas-free:

```solidity
TransferWithAuthorization(address from,address to,uint256 value,
    uint256 validAfter,uint256 validBefore,bytes32 nonce)
```

A second wallet (relayer) submits `transferWithAuthorization(...)` and pays
the gas. The contract checks, in order:

1. **Validity window** — `block.timestamp > validAfter` and
   `< validBefore`, otherwise it reverts as not-yet-valid / expired.
2. **Single use** — `authorizationState[from][nonce]` must be unused; it is
   marked used before the transfer, so replaying the same authorization
   reverts.
3. **Signature** — the EIP-712 digest must recover to `from`, so tampering
   with amount/recipient/window/nonce invalidates it.

`receiveWithAuthorization` (only the payee may submit) and
`cancelAuthorization` are also implemented, as in EIP-3009. `mint` is
permissionless because this is a test/assignment token, not a real asset.

Tests sign with `vm.sign` using a known test private key (`0xCAFE`, test
only) and submit from a separate relayer address.

## Files

- `src/AuthorizationToken13.sol`
- `test/AuthorizationToken13.t.sol`

## How to run

```bash
export PATH="$HOME/.foundry/bin:$PATH"
cd "Assignment 13 EIP-3009 Transfer With Authorization"
forge test --match-path 'test/*.t.sol' -vv
```

## What the tests prove

6 tests, all passing (holder has 100 AUTH, authorization is for 25 AUTH):

- `test_RelayerSubmitsHoldersAuthorization` — the relayer submits and pays
  gas; 25 AUTH move holder → recipient; nonce marked used.
- `test_AuthorizationWorksOnlyOnce` — replaying the identical authorization
  reverts with `Authorization13__AuthorizationAlreadyUsed`; paid once.
- `test_ExpiredAuthorizationReverts` — submission after `validBefore`
  reverts.
- `test_NotYetValidAuthorizationReverts` — submission before `validAfter`
  reverts, and the same authorization succeeds once the window opens.
- `test_TamperedAmountReverts` — doubling the amount invalidates the
  signature.
- `test_ReceiveWithAuthorizationOnlyPayeeSubmits` — a relayer cannot submit
  the receive variant; the payee can.

## Setup

Requires [Foundry](https://book.getfoundry.sh/getting-started/installation).

```bash
forge install foundry-rs/forge-std
forge install OpenZeppelin/openzeppelin-contracts@v5.1.0
forge build
forge test
```
