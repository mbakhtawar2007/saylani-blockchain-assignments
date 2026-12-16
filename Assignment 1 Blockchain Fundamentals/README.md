# Assignment 1: Blockchain Fundamentals

**Student:** Muhammad Bakhtawar  
**Course:** Saylani Tech Bootcamps — Blockchain 8.0  
**Assignment list prepared by:** Muhammad Sameer

# Assignment 1 — Blockchain Fundamentals

## Objective

Trace a Bitcoin payment from a wallet to a confirmed block. Explain what nodes
check, what miners do, and how Ethereum extends this model by letting users run
smart contracts.

This is a theory assignment: there is no contract or test for it. The practical
assignments that follow (2–7) build directly on the ideas explained here.

## 1. The core idea: a shared, append-only ledger

A blockchain is a ledger (a record of who owns what) that is copied across
thousands of independent computers called **nodes**, instead of being kept by
one bank or company. Records are grouped into **blocks**, and each block
contains a cryptographic hash (a fingerprint) of the previous block. That hash
link is what makes the chain tamper-evident: if anyone changed an old
transaction, that block's hash would change, which would break the link stored
in the next block, and every block after it — so the tampering is immediately
visible to every node holding an honest copy.

There is no central authority deciding what is true. Instead, every node
independently checks every transaction and block against the same set of
rules (the **consensus rules**), and the network converges on the chain that
follows those rules and has the most accumulated work (in Bitcoin) behind it.

## 2. Tracing a Bitcoin payment, step by step

Suppose Alice wants to pay Bob 0.5 BTC.

### Step 1 — Alice's wallet builds the transaction

Bitcoin does not track account balances the way a bank does. It uses the
**UTXO model** (Unspent Transaction Output): Alice's "balance" is really a
collection of chunks of bitcoin she received in earlier transactions and has
not spent yet, like banknotes of different denominations in a physical wallet.

To pay Bob, her wallet:

1. Selects one or more of her UTXOs whose total covers 0.5 BTC plus a small
   network fee (for example, a single 0.8 BTC UTXO).
2. Creates a transaction with **inputs** (the UTXOs being spent) and
   **outputs**: 0.5 BTC locked to Bob's address, and the change
   (0.8 − 0.5 − fee) locked back to a new address belonging to Alice.
3. **Signs** the transaction with her private key. The signature proves she
   owns the UTXOs being spent without revealing the private key itself.
   Anyone can verify the signature against her public key/address, but nobody
   can forge it.

Note what has *not* happened yet: no money has moved. Alice has only created a
signed instruction. The fee is not a separate field — it is simply whatever is
left over: `sum(inputs) − sum(outputs)`. That leftover is what a miner will
collect for including the transaction.

### Step 2 — The transaction is broadcast to the network

Alice's wallet sends the signed transaction to the Bitcoin nodes it is
connected to. Each node checks it (see Section 3) and, if valid, relays it to
its peers, so it spreads across the whole network within seconds. Valid but
not-yet-confirmed transactions wait in each node's **mempool** (memory pool).

At this point Bob's wallet can *see* the incoming payment, but it is
**unconfirmed**: it is only a promise floating in mempools, not yet written
into the ledger. If Alice had also signed a conflicting transaction spending
the same UTXO to someone else (a **double-spend** attempt), only one of the two
can ever be confirmed.

### Step 3 — A miner selects transactions and builds a block

Miners compete to produce the next block. Each miner assembles a candidate
block containing:

- a **coinbase transaction** that pays the miner the block subsidy (newly
  created bitcoin, currently 3.125 BTC after the 2024 halving) plus the sum of
  all fees from the included transactions, and
- a selection of mempool transactions — normally those paying the highest fee
  per byte first, because block space is limited and miners want to maximise
  fee income. This is why paying a higher fee gets a payment confirmed faster
  when the network is busy.

The block header contains, among other things, the hash of the previous block
and a **Merkle root**: a single hash that summarises every transaction in the
block, so changing any transaction changes the Merkle root and therefore the
block's hash.

### Step 4 — Proof of Work: the mining race

To make a block acceptable to the network, the miner must solve a
computational puzzle called **Proof of Work (PoW)**: find a number (the
**nonce**, plus other tweakable fields) such that the hash of the block header
is below a target value set by the network's **difficulty**. Hashing is a
one-way function — there is no shortcut, so miners simply try billions of
nonce values per second until one produces a hash low enough.

The difficulty is retargeted every 2,016 blocks (roughly two weeks) so that,
whatever the total mining power, a block is found on average every 10 minutes.
This is the security mechanism: rewriting history would require redoing all
that computational work faster than the rest of the network combined, which is
prohibitively expensive.

### Step 5 — The block is broadcast and every node verifies it

When a miner finds a valid nonce, it broadcasts the completed block. Every
node that receives it independently verifies the whole block (Section 3). If
valid, the node appends it to its copy of the chain, removes the included
transactions from its mempool, and updates its UTXO set: Alice's old UTXO is
now spent, Bob has a new 0.5 BTC UTXO, and Alice has her change UTXO.

Alice's payment now has **1 confirmation**. Each further block built on top
adds another confirmation. Because a competing chain could in principle
overtake the current one (a **reorganisation**, or reorg), payments become
more final with depth — 6 confirmations is the traditional rule of thumb for
treating a large Bitcoin payment as settled. Finality in Bitcoin is therefore
*probabilistic*: it strengthens with every block rather than flipping from
"no" to "yes" at one instant.

## 3. What nodes check

A full node trusts nobody — not miners, not other nodes. For every transaction
it checks, among other things:

- **Format and size**: the transaction is well-formed and within size limits.
- **Inputs exist and are unspent**: every input references a real UTXO that has
  not already been spent (this is what prevents double-spending).
- **Signatures are valid**: each input carries a valid signature/script proof
  from the owner of the UTXO being spent.
- **No money from nowhere**: the sum of outputs does not exceed the sum of
  inputs (the difference is the fee).
- **Amounts are sane**: outputs are positive and within the total supply cap.

For every block it additionally checks:

- **Proof of Work is valid**: the header hash really is below the current
  difficulty target.
- **Correct parent**: the block references the hash of the previous block.
- **Merkle root matches**: the header's Merkle root really summarises the
  block's transactions.
- **Coinbase is honest**: the miner pays itself no more than the allowed
  subsidy plus the actual fees of the included transactions.
- **Every transaction in the block is valid** by the transaction rules above.

A block or transaction that breaks any rule is simply rejected and not
relayed, no matter who produced it. That is the sense in which the network is
trustless: rules are enforced by everyone, for everyone.

## 4. What miners do (and do not do)

Miners:

- collect valid transactions from the mempool, usually prioritising higher
  fees;
- assemble candidate blocks and race to solve the Proof-of-Work puzzle;
- earn the block subsidy plus transaction fees when they win;
- by extending the chain, make confirmed history progressively harder to
  rewrite — this is the service the subsidy and fees pay for.

Miners do **not** decide whether a transaction is valid, cannot spend other
people's bitcoin (they have no signatures), cannot create bitcoin beyond the
subsidy schedule, and cannot force nodes to accept an invalid block. Their
power is limited to choosing *which* valid transactions to include and in what
order.

## 5. How Ethereum extends the model: smart contracts

Ethereum keeps the same foundations — a chain of hash-linked blocks, nodes
that independently verify everything, digital signatures, and fees paid for
scarce block space — but generalises what a transaction can do.

### From "send money" to "run a program"

A Bitcoin transaction is essentially a payment instruction: spend these UTXOs,
create those outputs. Bitcoin's scripting language is deliberately limited.

Ethereum instead has a built-in computer, the **Ethereum Virtual Machine
(EVM)**, replicated on every node. A transaction can:

1. transfer ETH between accounts, or
2. **deploy a smart contract** — a program stored on-chain at its own address,
   with its own persistent storage and possibly its own ETH balance, or
3. **call a function** on an already-deployed contract, executing its code.

Because every node re-executes the same code and checks the result, a smart
contract behaves like a vending machine that nobody owns and nobody can
secretly reprogram: the rules are the code, the code is public, and it runs
exactly as written whenever anyone calls it. That is what makes applications
like the token, NFT, marketplace and factory contracts in Assignments 4–7
possible: ownership records, payment rules and access control ("only the owner
may withdraw") are enforced by the contract itself, not by a company's server.

### Accounts instead of UTXOs

Ethereum uses an **account model**: each address has a balance (and contracts
additionally have code and storage), closer to a bank account than to
banknotes. A transaction increments the sender's **nonce** (a counter), which
prevents replaying the same signed transaction twice.

### Gas: paying for computation

Running code costs resources, so every EVM operation has a price in **gas**.
The sender sets a gas limit and pays `gas used × gas price` in ETH. If the
computation runs out of gas, the transaction reverts (state changes are undone)
but the fee is still paid — this stops infinite loops and spam from clogging
the network. Reading state with a `view` call off-chain costs no gas, because
no node has to agree on a state change (Assignment 2 demonstrates this
distinction).

### Consensus: validators instead of miners

Since "The Merge" in September 2022, Ethereum no longer uses Proof of Work.
**Validators** lock up (stake) ETH and take turns proposing and attesting to
blocks under **Proof of Stake (PoS)**; dishonest behaviour can be punished by
slashing part of the stake. Blocks arrive roughly every 12 seconds, and
finality becomes explicit: after about two epochs (~13 minutes) a checkpoint
is finalised and cannot be reverted without burning a large amount of staked
ETH. The roles map across — miners/validators order transactions and extend
the chain, nodes verify everything — but the security deposit is staked ETH
rather than spent electricity.

## 6. Summary comparison

| Aspect | Bitcoin | Ethereum |
| --- | --- | --- |
| Purpose | Peer-to-peer electronic cash / store of value | Programmable blockchain ("world computer") |
| State model | UTXOs (unspent outputs) | Accounts with balances (+ contract storage) |
| Transactions | Payments (limited scripting) | Payments, contract deployment, contract calls |
| Programs | Deliberately restricted scripts | Full smart contracts on the EVM |
| Fees | Leftover of inputs − outputs, per byte | Gas used × gas price |
| Consensus today | Proof of Work (miners) | Proof of Stake (validators) |
| Block time | ~10 minutes | ~12 seconds |
| Finality | Probabilistic, strengthens per confirmation | Explicit finalised checkpoints |

In one sentence: Bitcoin proved that a network of strangers can agree on a
single ledger of payments without a central authority, and Ethereum extended
that same idea from agreeing on *payments* to agreeing on the *execution of
programs* — which is what the rest of these assignments build on.
