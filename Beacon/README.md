# Beacon - Decentralized Resource Governance Protocol

## Overview

Beacon is a Bitcoin-powered smart contract protocol designed for transparent resource allocation, community-driven decision making, and collective governance. Built on the Stacks blockchain, Beacon enables communities to submit, vote on, and manage resource proposals through a stake-weighted voting system.

## Features

- **Proposal Submission**: Community members can submit resource proposals across different categories
- **Stake-Weighted Voting**: Voting power is proportional to locked STX tokens
- **Transparent Allocation**: All proposals and votes are publicly visible on-chain
- **Time-Bound Voting**: Proposals have a fixed voting period (~7 days)
- **Multiple Categories**: Support for community grants, development funds, and ecosystem support
- **Automatic Resolution**: Proposals are automatically approved or denied based on vote tallies

## How It Works

### 1. Register Voter Balance
Users lock STX tokens to participate in governance:
```clarity
(contract-call? .beacon-governance register-voter-balance u1000000)
```

### 2. Submit Proposals
Create a new resource proposal (requires minimum balance):
```clarity
(contract-call? .beacon-governance submit-resource-proposal
  "Community Event Fund"
  "Funding for quarterly community meetups and hackathons"
  "community-grant")
```

### 3. Vote on Proposals
Participate in active proposals with weighted votes:
```clarity
(contract-call? .beacon-governance participate-in-proposal u1 "endorse")
```

### 4. Conclude Voting
After the voting period expires, finalize the proposal:
```clarity
(contract-call? .beacon-governance conclude-proposal-voting u1)
```

### 5. Withdraw Balance
Unlock your STX tokens after participation:
```clarity
(contract-call? .beacon-governance deregister-voter-balance u1000000)
```

## Proposal Categories

- **community-grant**: Funding for community events, education, and outreach
- **development-fund**: Resources for protocol development and improvements
- **ecosystem-support**: Support for ecosystem tools, infrastructure, and services

## Constants

| Constant | Value | Description |
|----------|-------|-------------|
| `VOTING-PERIOD` | 1008 blocks | Approximately 7 days |
| `MIN-VOTER-BALANCE` | 1,000,000 micro-STX | Minimum stake to submit proposals |

## Error Codes

| Code | Name | Description |
|------|------|-------------|
| 100 | ERR-PERMISSION-DENIED | Caller lacks required permissions |
| 101 | ERR-PROPOSAL-NOT-FOUND | Proposal ID doesn't exist |
| 102 | ERR-VOTING-EXPIRED | Voting period has ended or not yet ended |
| 103 | ERR-VOTER-ALREADY-PARTICIPATED | User already voted on this proposal |
| 104 | ERR-INSUFFICIENT-VOTER-BALANCE | Insufficient locked balance |
| 105 | ERR-INVALID-PROPOSAL-CATEGORY | Invalid proposal category |

## Read-Only Functions

- `get-proposal-details(proposal-id)` - Retrieve full proposal information
- `get-voter-participation(proposal-id, voter)` - Check a voter's participation
- `get-voter-balance(voter)` - Get a user's locked balance
- `get-total-locked()` - Total STX locked in the contract
- `get-total-proposals()` - Total number of proposals created

## Security Considerations

- **No Double Voting**: Each address can only vote once per proposal
- **Time Locks**: Proposals cannot be concluded before the voting period expires
- **Stake Requirements**: Minimum balance required to prevent spam proposals
- **Immutable Votes**: Votes cannot be changed once cast


## Use Cases

- **DAOs**: Decentralized autonomous organizations managing treasury funds
- **Community Funds**: Transparent allocation of community resources
- **Grant Programs**: Merit-based funding for ecosystem projects
- **Protocol Governance**: Community-driven protocol parameter changes

## Roadmap

- [ ] Quadratic voting mechanism
- [ ] Delegation system
- [ ] Proposal amendments
- [ ] Multi-signature execution
- [ ] Integration with on-chain identity systems
