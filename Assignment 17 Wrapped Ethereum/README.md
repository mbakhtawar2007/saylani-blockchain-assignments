# Assignment 17: Wrapped Ethereum (WETH)

**Student:** Muhammad Bakhtawar  
**Course:** Saylani Tech Bootcamps — Blockchain 8.0  
**Assignment list prepared by:** Muhammad Sameer

# Assignment 17 — Wrapped Ethereum (WETH)

## Objective
Build a wrapper that mints one WETH for each ETH deposited, and unwrap part
of the balance by burning WETH and returning the same amount of ETH.

## Design
**`WrappedEtherA17`** extends OpenZeppelin `ERC20` ("Wrapped Ether",
"WETH", 18 decimals — matching ETH's wei denomination, so amounts map 1:1
in wei).

ETH itself is not an ERC-20 token, so contracts built around the ERC-20
interface cannot hold/transfer it uniformly. WETH solves this: the wrapper
contract holds the ETH and issues an ERC-20 claim on it.

- `deposit()` (payable) — mints `msg.value` WETH to the sender; zero-value
  deposits revert with `ZeroDeposit`. Emits `Deposit`.
- `receive()` — plain ETH transfers are treated as deposits and mint WETH
  to the sender (canonical WETH behaviour).
- `withdraw(amount)` — burns `amount` of the caller's WETH first
  (checks-effects-interactions, so a reentrant receiver cannot double
  withdraw), then sends the same amount of ETH back via `call()`, reverting
  with `EthTransferFailed` if the transfer fails. Withdrawing more than the
  balance reverts inside ERC-20's `_burn` (`ERC20InsufficientBalance`).
  Emits `Withdrawal`.

Invariant: `address(weth).balance == weth.totalSupply()` at all times —
every WETH is backed by exactly 1 wei held by the contract. (ETH force-sent
via `selfdestruct` could break the equality in the surplus direction, as
with canonical WETH; it can never make the contract under-backed.)

## Files
- `src/WrappedEtherA17.sol`
- `test/Assignment17WETH.t.sol`

## How to run
```bash
export PATH="$HOME/.foundry/bin:$PATH"
cd "Assignment 17 Wrapped Ethereum"
forge test --match-path "test/*" -vv
```

## What the tests prove
1. `test_DepositMintsOneToOne` — 3 ETH in mints 3 WETH; supply and contract
   ETH balance both 3 ether; name/symbol/decimals correct.
2. `test_PartialWithdraw` — unwrapping 1.25 of 3 WETH returns 1.25 ETH and
   leaves 1.75 WETH, supply and backing both 1.75 ether.
3. `test_FullWithdraw` — unwrapping everything returns every wei.
4. `test_ReceiveFallbackDeposits` — sending plain ETH mints WETH via
   `receive()`.
5. `test_TransferThenWithdrawByRecipient` — WETH transfers like any ERC-20
   and the recipient can unwrap it.
6. `test_BackingInvariantAcrossUsers` — with multiple depositors,
   contract ETH balance equals total supply.
7. `test_OverWithdrawReverts` / `test_WithdrawWithoutBalanceReverts` —
   withdrawing more than held reverts, balances unchanged.
8. `test_ZeroDepositReverts` — zero-value deposit reverts.

## Setup

Requires [Foundry](https://book.getfoundry.sh/getting-started/installation).

```bash
forge install foundry-rs/forge-std
forge install OpenZeppelin/openzeppelin-contracts@v5.1.0
forge build
forge test
```
