# SpecDAO

Professional voting protocol for technical specification adoption and industry best practice standardization via stake-weighted consensus mechanisms.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage](#usage)
- [Contract Functions](#contract-functions)
- [Deployment](#deployment)
- [Security Notes](#security-notes)
- [License](#license)

## Overview

SpecDAO is a decentralized autonomous organization (DAO) built on the Stacks blockchain using Clarity smart contracts. It enables communities to propose, discuss, and vote on technical specifications and industry best practices through a transparent, stake-weighted voting mechanism.

The protocol introduces the SPEC governance token, which holders can stake to participate in governance. Voting power is proportional to staked tokens, and the system supports delegation for passive token holders who wish to participate through representatives.

## Features

### Governance Token (SPEC)

- Native fungible token with 6 decimal places
- Token symbol: SPEC
- Mintable by contract owner for initial distribution
- Transferable standard SIP-010 compatible token

### Stake-Weighted Voting

- Token holders stake SPEC tokens to gain voting power
- Voting weight equals staked token amount
- Staking/unstaking available at any time (subject to active votes)

### Proposal System

- Create proposals for technical specification adoption
- Rich proposal metadata: title, description, specification URI, and category
- Configurable voting period (~10 days / 1440 blocks)
- Minimum stake requirement to create proposals (1 SPEC token)

### Delegation Mechanism

- Delegate voting power to trusted representatives
- Full delegation transfer (delegated power = delegator's stake)
- Revocable delegation at any time
- Prevents governance centralization while enabling passive participation

### Quorum and Approval Requirements

- 20% quorum requirement (of total staked supply)
- 51% approval threshold for proposal passage
- Automatic proposal finalization after voting period

## Technical Specifications

| Parameter | Value | Description |
|-----------|-------|-------------|
| Blockchain | Stacks | Bitcoin Layer 2 |
| Language | Clarity | Decidable smart contract language |
| Token Standard | SIP-010 | Fungible token standard |
| Token Decimals | 6 | Precision level |
| Voting Period | 1440 blocks | ~10 days at 10 min/block |
| Quorum | 20% | Minimum participation required |
| Approval Threshold | 51% | Votes needed to pass |
| Min Proposal Stake | 1,000,000 | 1 SPEC token (with decimals) |

### Proposal Status Codes

| Status | Code | Description |
|--------|------|-------------|
| Active | 1 | Currently accepting votes |
| Passed | 2 | Approved by voters |
| Rejected | 3 | Did not meet quorum or threshold |
| Executed | 4 | Implementation confirmed |

### Error Codes

| Error | Code | Description |
|-------|------|-------------|
| ERR-NOT-AUTHORIZED | u100 | Caller lacks permission |
| ERR-PROPOSAL-NOT-FOUND | u101 | Invalid proposal ID |
| ERR-PROPOSAL-EXPIRED | u102 | Voting period ended |
| ERR-PROPOSAL-NOT-ACTIVE | u103 | Proposal not in active state |
| ERR-ALREADY-VOTED | u104 | Duplicate vote attempt |
| ERR-INSUFFICIENT-STAKE | u105 | Not enough staked tokens |
| ERR-INVALID-PROPOSAL | u106 | Malformed proposal data |
| ERR-PROPOSAL-STILL-ACTIVE | u107 | Voting period not ended |
| ERR-ALREADY-EXECUTED | u108 | Proposal already executed |
| ERR-QUORUM-NOT-MET | u109 | Insufficient participation |
| ERR-TRANSFER-FAILED | u110 | Token transfer error |
| ERR-ZERO-AMOUNT | u111 | Invalid zero amount |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.0.0 or higher
- [Node.js](https://nodejs.org/) v16 or higher (for testing)
- [Stacks CLI](https://docs.stacks.co/docs/cli/) (for deployment)

### Setup

1. Clone the repository:

```bash
git clone https://github.com/your-org/SpecDAO.git
cd SpecDAO
```

2. Install Clarinet (if not already installed):

```bash
# macOS
brew install clarinet

# Linux/Windows
# See https://github.com/hirosystems/clarinet#installation
```

3. Verify installation:

```bash
cd SpecDAO_contract
clarinet check
```

4. Run tests:

```bash
clarinet test
```

## Usage

### Token Operations

#### Minting Tokens (Contract Owner Only)

```clarity
(contract-call? .SpecDAO mint u1000000000 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

#### Staking Tokens

```clarity
;; Stake 100 SPEC tokens (with 6 decimals)
(contract-call? .SpecDAO stake u100000000)
```

#### Unstaking Tokens

```clarity
;; Unstake 50 SPEC tokens
(contract-call? .SpecDAO unstake u50000000)
```

### Delegation

#### Delegate Voting Power

```clarity
(contract-call? .SpecDAO delegate-to 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

#### Remove Delegation

```clarity
(contract-call? .SpecDAO remove-delegation)
```

### Proposal Lifecycle

#### Create a Proposal

```clarity
(contract-call? .SpecDAO create-proposal
    "EIP-4844 Implementation Standard"
    u"Proposal to adopt EIP-4844 blob transaction format as the standard for data availability layers in our ecosystem."
    "https://specs.example.com/eip-4844-adoption"
    "Data Availability"
)
```

#### Vote on a Proposal

```clarity
;; Vote in favor
(contract-call? .SpecDAO vote u1 true)

;; Vote against
(contract-call? .SpecDAO vote u1 false)
```

#### Finalize a Proposal

```clarity
;; Call after voting period ends
(contract-call? .SpecDAO finalize-proposal u1)
```

#### Mark as Executed

```clarity
;; Mark passed proposal as implemented
(contract-call? .SpecDAO mark-executed u1)
```

### Query Functions

```clarity
;; Get proposal details
(contract-call? .SpecDAO get-proposal u1)

;; Check voting power
(contract-call? .SpecDAO get-voting-power 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)

;; Check if proposal has quorum
(contract-call? .SpecDAO has-quorum u1)

;; Get current approval percentage
(contract-call? .SpecDAO get-approval-percentage u1)

;; Check if voting is still active
(contract-call? .SpecDAO is-voting-active u1)
```

## Contract Functions

### Public Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `mint` | `amount: uint`, `recipient: principal` | Mint governance tokens (owner only) |
| `stake` | `amount: uint` | Stake tokens for voting power |
| `unstake` | `amount: uint` | Withdraw staked tokens |
| `delegate-to` | `delegate: principal` | Delegate voting power |
| `remove-delegation` | - | Revoke delegation |
| `create-proposal` | `title: string-ascii`, `description: string-utf8`, `spec-uri: string-ascii`, `category: string-ascii` | Submit new proposal |
| `vote` | `proposal-id: uint`, `vote-for: bool` | Cast vote on proposal |
| `finalize-proposal` | `proposal-id: uint` | Close voting and determine outcome |
| `mark-executed` | `proposal-id: uint` | Mark passed proposal as executed |

### Read-Only Functions

| Function | Parameters | Returns | Description |
|----------|------------|---------|-------------|
| `get-proposal` | `proposal-id: uint` | `optional proposal` | Fetch proposal details |
| `get-vote` | `proposal-id: uint`, `voter: principal` | `optional vote` | Get vote record |
| `get-stake` | `staker: principal` | `uint` | Get staked balance |
| `get-delegate` | `delegator: principal` | `optional principal` | Get assigned delegate |
| `get-delegated-power` | `delegate: principal` | `uint` | Get total delegated power |
| `get-voting-power` | `voter: principal` | `uint` | Get total voting power |
| `get-proposal-count` | - | `uint` | Total proposals created |
| `get-total-staked` | - | `uint` | Total tokens staked |
| `has-quorum` | `proposal-id: uint` | `bool` | Check quorum status |
| `get-approval-percentage` | `proposal-id: uint` | `uint` | Current approval % |
| `is-voting-active` | `proposal-id: uint` | `bool` | Check voting period |
| `get-balance` | `account: principal` | `uint` | Token balance |
| `get-name` | - | `string` | Token name |
| `get-symbol` | - | `string` | Token symbol (SPEC) |
| `get-decimals` | - | `uint` | Token decimals (6) |
| `get-total-supply` | - | `uint` | Total token supply |

## Deployment

### Testnet Deployment

1. Configure your Stacks wallet:

```bash
stx make_keychain -t > keychain.json
```

2. Fund your testnet address from the [Stacks Faucet](https://explorer.stacks.co/sandbox/faucet?chain=testnet).

3. Deploy with Clarinet:

```bash
cd SpecDAO_contract
clarinet deployments apply -p deployments/default.devnet-plan.yaml
```

### Mainnet Deployment

1. Update the deployment plan for mainnet in `deployments/default.mainnet-plan.yaml`.

2. Ensure sufficient STX for deployment fees.

3. Deploy:

```bash
clarinet deployments apply -p deployments/default.mainnet-plan.yaml --mainnet
```

### Post-Deployment

1. Verify contract on Stacks Explorer
2. Mint initial token supply
3. Distribute tokens to stakeholders
4. Create initial governance proposals

## Security Notes

### Access Control

- **Contract Owner**: Only the deploying address can mint new tokens. This is set at deployment and cannot be changed.
- **Proposal Creation**: Requires minimum stake (1 SPEC token) to prevent spam.
- **Execution Rights**: Only contract owner or original proposer can mark proposals as executed.

### Voting Integrity

- **Single Vote**: Each address can only vote once per proposal.
- **Time-Bound**: Votes only accepted during the active voting period.
- **Immutable Votes**: Once cast, votes cannot be changed or withdrawn.
- **Stake Lock**: Voting power is calculated at vote time; subsequent unstaking does not affect recorded votes.

### Known Considerations

1. **Delegation Timing**: Delegation changes take effect immediately. Users should delegate before voting periods begin for consistent representation.

2. **Flash Loan Resistance**: Voting power is based on staked tokens held in the contract, providing some protection against flash loan attacks.

3. **Quorum Gaming**: The 20% quorum is calculated against total staked supply, not total token supply. This incentivizes broad staking participation.

4. **Finalization Requirement**: Proposals must be explicitly finalized after the voting period. Anyone can call `finalize-proposal` to trigger outcome determination.

### Audit Status

This contract has not been formally audited. Use at your own risk. A professional security audit is recommended before mainnet deployment with significant value.

### Recommended Practices

- Test thoroughly on testnet before mainnet deployment
- Start with conservative token distribution
- Implement gradual decentralization of minting authority
- Monitor proposals and voting patterns for anomalies
- Consider timelock mechanisms for executed proposals

## License

MIT License - see LICENSE file for details.

---

Built on [Stacks](https://www.stacks.co/) | Powered by [Clarity](https://clarity-lang.org/)
