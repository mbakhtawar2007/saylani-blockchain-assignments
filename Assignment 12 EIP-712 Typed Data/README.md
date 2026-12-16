# Assignment 12: EIP-712 Typed Structured Data

**Student:** Muhammad Bakhtawar  
**Course:** Saylani Tech Bootcamps — Blockchain 8.0  
**Assignment list prepared by:** Muhammad Sameer

# Assignment 12 — EIP-712 typed structured data

## Objective

Define a payment message with a recipient and amount. Sign it with a domain
that identifies the chain and verifying contract, then verify the signature
on-chain.

## Design

`PaymentVerifier712` extends OpenZeppelin's `EIP712` (domain name
`PaymentVerifier12`, version `1`; the domain separator also commits to
`chainId` and the contract's own address as `verifyingContract`). The
signed struct is:

```solidity
Payment(address recipient,uint256 amount)
```

`hashPayment(recipient, amount)` returns the full EIP-712 digest
`keccak256("\x19\x01" || domainSeparator || structHash)` that a wallet
would show and sign via `eth_signTypedData_v4`. `verify(...)` recovers the
signer with OpenZeppelin `ECDSA.tryRecover` and compares it to the expected
signer. The domain binding means the signature cannot be replayed for a
different amount, recipient, chain, or contract.

Tests sign with `vm.sign` using a known test private key (`0xB0B`, test
only).

## Files

- `src/PaymentVerifier712.sol`
- `test/PaymentVerifier712.t.sol`

## How to run

```bash
export PATH="$HOME/.foundry/bin:$PATH"
cd "Assignment 12 EIP-712 Typed Data"
forge test --match-path 'test/*.t.sol' -vv
```

## What the tests prove

5 tests, all passing:

- `test_ValidTypedSignatureVerifies` — a correctly signed payment verifies
  and recovers the signer.
- `test_WrongAmountFails` — increasing the amount by 1 invalidates it.
- `test_WrongRecipientFails` — swapping the recipient invalidates it.
- `test_SignatureBoundToVerifyingContract` — a second instance of the same
  contract has a different domain separator and rejects the signature.
- `test_SignatureBoundToChain` — after `vm.chainId(1)`, the signature made
  under the original chain's domain no longer verifies.

## Setup

Requires [Foundry](https://book.getfoundry.sh/getting-started/installation).

```bash
forge install foundry-rs/forge-std
forge install OpenZeppelin/openzeppelin-contracts@v5.1.0
forge build
forge test
```
