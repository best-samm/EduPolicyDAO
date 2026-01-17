# EduPolicyDAO

Educational policy voting contract enabling transparent decision-making on institutional standards through faculty-administration participation and oracles.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage Examples](#usage-examples)
- [Contract Functions](#contract-functions)
- [Deployment Guide](#deployment-guide)
- [Security Notes](#security-notes)
- [License](#license)

## Overview

EduPolicyDAO is a decentralized autonomous organization (DAO) smart contract built on the Stacks blockchain using Clarity. It provides a transparent and verifiable voting mechanism for educational institutions to make policy decisions. The contract supports role-based participation from faculty and administration members, with oracle integration for external data verification.

### Key Use Cases

- Faculty and administration collaborative policy voting
- Institutional standards approval processes
- Transparent educational governance
- Oracle-verified policy execution

## Features

### Role-Based Access Control

- **Faculty Members**: Voting weight of 1, can create and vote on proposals
- **Administration Members**: Voting weight of 2, can create and vote on proposals
- **Oracles**: External verifiers for proposal data and outcomes
- **Contract Owner**: Administrative privileges for member and oracle management

### Proposal Management

- Create policy proposals with title, description, and category
- Time-limited voting periods (144 blocks, approximately 24 hours)
- Automatic vote tallying with weighted voting
- Proposal finalization with quorum and approval checks

### Voting Mechanism

- Weighted voting based on member role
- One vote per member per proposal
- 30% quorum requirement
- 51% approval threshold for passage

### Oracle Integration

- Oracle verification for passed proposals
- Execution data attachment for verified proposals
- Owner-controlled proposal execution

## Technical Specifications

| Parameter | Value |
|-----------|-------|
| Blockchain | Stacks |
| Language | Clarity |
| Version | 1.0.0 |
| Voting Period | 144 blocks (~24 hours) |
| Quorum Requirement | 30% |
| Approval Threshold | 51% |
| Faculty Voting Weight | 1 |
| Admin Voting Weight | 2 |

### Status Codes

| Status | Code | Description |
|--------|------|-------------|
| ACTIVE | 1 | Proposal is open for voting |
| PASSED | 2 | Proposal met quorum and approval threshold |
| REJECTED | 3 | Proposal failed to meet requirements |
| EXECUTED | 4 | Proposal has been executed |

### Role Codes

| Role | Code |
|------|------|
| Faculty | 1 |
| Admin | 2 |
| Oracle | 3 |

### Error Codes

| Error | Code | Description |
|-------|------|-------------|
| ERR-NOT-AUTHORIZED | u100 | Caller lacks required permissions |
| ERR-ALREADY-MEMBER | u101 | Account is already registered |
| ERR-NOT-MEMBER | u102 | Account is not a member |
| ERR-PROPOSAL-NOT-FOUND | u103 | Proposal ID does not exist |
| ERR-PROPOSAL-EXPIRED | u104 | Voting period has ended |
| ERR-ALREADY-VOTED | u105 | Member has already voted |
| ERR-VOTING-CLOSED | u106 | Voting is not open |
| ERR-INVALID-PROPOSAL | u107 | Proposal data is invalid |
| ERR-PROPOSAL-ACTIVE | u108 | Proposal voting still active |
| ERR-NOT-ORACLE | u109 | Caller is not an oracle |
| ERR-ALREADY-EXECUTED | u110 | Proposal already executed |
| ERR-QUORUM-NOT-MET | u111 | Quorum not reached |
| ERR-INVALID-ROLE | u112 | Invalid role specified |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v1.0.0 or later)
- [Node.js](https://nodejs.org/) (v16 or later)
- [npm](https://www.npmjs.com/) or [yarn](https://yarnpkg.com/)

### Setup

1. Clone the repository:

```bash
git clone https://github.com/your-org/EduPolicyDAO.git
cd EduPolicyDAO
```

2. Install dependencies:

```bash
cd EduPolicyDAO_contract
npm install
```

3. Check the contract syntax:

```bash
clarinet check
```

4. Run tests:

```bash
clarinet test
```

Or using Vitest:

```bash
npm test
```

### Project Structure

```
EduPolicyDAO/
├── README.md
├── .gitignore
└── EduPolicyDAO_contract/
    ├── Clarinet.toml
    ├── contracts/
    │   └── EduPolicyDAO.clar
    ├── tests/
    ├── settings/
    ├── package.json
    ├── tsconfig.json
    └── vitest.config.js
```

## Usage Examples

### Adding Members (Owner Only)

```clarity
;; Add a faculty member
(contract-call? .EduPolicyDAO add-member 'ST1FACULTY... u1)

;; Add an administration member
(contract-call? .EduPolicyDAO add-member 'ST1ADMIN... u2)
```

### Managing Oracles (Owner Only)

```clarity
;; Add an oracle
(contract-call? .EduPolicyDAO add-oracle 'ST1ORACLE...)

;; Remove an oracle
(contract-call? .EduPolicyDAO remove-oracle 'ST1ORACLE...)
```

### Creating a Proposal (Members Only)

```clarity
;; Create a new policy proposal
(contract-call? .EduPolicyDAO create-proposal
    "Update Grading Standards"
    "Proposal to implement a standardized grading rubric across all departments for consistency and fairness."
    "Academic Standards"
)
```

### Voting on a Proposal (Members Only)

```clarity
;; Vote in favor
(contract-call? .EduPolicyDAO vote u1 true)

;; Vote against
(contract-call? .EduPolicyDAO vote u1 false)
```

### Finalizing a Proposal

```clarity
;; Finalize after voting period ends
(contract-call? .EduPolicyDAO finalize-proposal u1)
```

### Oracle Verification

```clarity
;; Oracle verifies a passed proposal
(contract-call? .EduPolicyDAO oracle-verify u1 "Verified by external governance board on 2024-01-15")
```

### Executing a Proposal (Owner Only)

```clarity
;; Execute a verified proposal
(contract-call? .EduPolicyDAO execute-proposal u1)
```

### Reading Proposal Information

```clarity
;; Get proposal details
(contract-call? .EduPolicyDAO get-proposal u1)

;; Check if voting is open
(contract-call? .EduPolicyDAO is-voting-open u1)

;; Get voting time remaining
(contract-call? .EduPolicyDAO get-voting-time-remaining u1)

;; Check quorum status
(contract-call? .EduPolicyDAO check-quorum u1)

;; Get voting statistics
(contract-call? .EduPolicyDAO get-voting-stats)
```

## Contract Functions

### Administrative Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `transfer-ownership` | `new-owner: principal` | Transfer contract ownership |
| `add-member` | `account: principal, role: uint` | Add a faculty (1) or admin (2) member |
| `remove-member` | `account: principal` | Deactivate a member |
| `add-oracle` | `oracle-address: principal` | Register an oracle |
| `remove-oracle` | `oracle-address: principal` | Unregister an oracle |

### Proposal Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `create-proposal` | `title: string-ascii(100), description: string-ascii(500), category: string-ascii(50)` | Create a new proposal |
| `vote` | `proposal-id: uint, vote-for: bool` | Cast a vote on a proposal |
| `finalize-proposal` | `proposal-id: uint` | Finalize voting and determine outcome |

### Oracle Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `oracle-verify` | `proposal-id: uint, execution-data: string-ascii(200)` | Verify a passed proposal |
| `execute-proposal` | `proposal-id: uint` | Execute a verified proposal (owner only) |

### Read-Only Functions

| Function | Parameters | Returns |
|----------|------------|---------|
| `get-owner` | None | Contract owner principal |
| `get-proposal` | `proposal-id: uint` | Proposal details (optional) |
| `get-member` | `account: principal` | Member details (optional) |
| `check-is-member` | `account: principal` | Boolean membership status |
| `check-is-oracle` | `account: principal` | Boolean oracle status |
| `get-vote` | `proposal-id: uint, voter: principal` | Vote details (optional) |
| `get-proposal-count` | None | Total proposal count |
| `get-voting-stats` | None | Voting statistics tuple |
| `check-quorum` | `proposal-id: uint` | Boolean quorum status |
| `get-proposal-status` | `proposal-id: uint` | Proposal status (optional) |
| `is-voting-open` | `proposal-id: uint` | Boolean voting status |
| `get-voting-time-remaining` | `proposal-id: uint` | Blocks remaining (optional) |

## Deployment Guide

### Local Development

1. Start a local Clarinet console:

```bash
cd EduPolicyDAO_contract
clarinet console
```

2. Deploy and interact with the contract in the REPL.

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Generate a deployment plan:

```bash
clarinet deployments generate --testnet
```

3. Apply the deployment:

```bash
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`

2. Ensure you have sufficient STX for deployment fees

3. Generate deployment plan:

```bash
clarinet deployments generate --mainnet
```

4. Review the deployment plan carefully

5. Apply the deployment:

```bash
clarinet deployments apply --mainnet
```

### Post-Deployment Setup

After deploying the contract, perform the following initialization steps:

1. **Add Initial Members**: Register faculty and administration members using `add-member`
2. **Register Oracles**: Add trusted oracle addresses using `add-oracle`
3. **Verify Configuration**: Use `get-voting-stats` to confirm member counts

## Security Notes

### Access Control

- Only the contract owner can add/remove members and oracles
- Only the contract owner can execute verified proposals
- Only registered members can create proposals and vote
- Only registered oracles can verify proposals

### Voting Integrity

- Each member can only vote once per proposal
- Votes cannot be changed after submission
- Voting weight is determined at vote time based on member role
- Proposals cannot be modified after creation

### Time-Based Security

- Voting period is enforced by block height (144 blocks)
- Proposals cannot be finalized until voting period ends
- Proposals cannot receive votes after expiration

### Oracle Trust Model

- Oracles are trusted third parties registered by the contract owner
- Oracle verification is required before proposal execution
- Execution data provides an audit trail

### Recommendations

1. **Multi-Signature**: Consider implementing multi-sig for owner functions in production
2. **Oracle Redundancy**: Use multiple oracles for critical verifications
3. **Audit**: Conduct a professional security audit before mainnet deployment
4. **Gradual Rollout**: Test thoroughly on testnet before mainnet deployment
5. **Access Management**: Regularly review and update member and oracle lists
6. **Monitoring**: Implement off-chain monitoring for proposal and voting activity

### Known Limitations

- String lengths are limited (title: 100, description: 500, category: 50, execution-data: 200)
- Voting weight is fixed at registration time
- No delegation mechanism for votes
- No proposal amendment process
- Single owner model (consider upgrades for production)

## License

This project is open source. Please review the license file for specific terms and conditions.

---

Built with Clarity on the Stacks blockchain.
