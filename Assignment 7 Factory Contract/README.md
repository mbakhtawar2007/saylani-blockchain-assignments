# Assignment 7: Factory Contract

**Student:** Muhammad Bakhtawar
**Course:** Saylani Tech Bootcamps — Blockchain 8.0

## Objective

To make a factory: one contract that creates new contracts for users.

## What I made

- Contract: `src/A07ProjectFactory.sol`
- `createProject()` creates a new token, NFT and marketplace for a project, and saves their addresses.
- `getProjectsByCreator()` returns the projects made by one person.
- Only the project's own marketplace can mint its NFTs.

## How to run

```bash
cd "Assignment 7 Factory Contract"
forge test
```

## Tests

5 tests, all passing. They check that:

- creating a project deploys all three contracts
- each creator sees only their own projects
- the created marketplace can sell an NFT for 5 tokens
- creating a project with an empty name fails
