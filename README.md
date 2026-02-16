# CircularChain

A decentralized circular economy governance protocol built on the Stacks blockchain. CircularChain enables collective voting on regenerative programs and earth-positive policies with tokenized incentives and impact verification oracles.

## Overview

CircularChain combines governance, tokenomics, and real-world impact verification to create a transparent platform for funding and tracking regenerative initiatives. The protocol leverages blockchain technology to ensure accountability, democratic participation, and measurable environmental outcomes.

## Features

- **Decentralized Governance**: Token-weighted voting system for democratic decision-making on regenerative programs
- **SIP-010 Token Standard**: Fully compliant fungible token (CIRC) with 1 billion total supply and 6 decimal places
- **Proposal System**: Create and vote on proposals for regenerative, earth-positive, and circular economy initiatives
- **Impact Verification Oracles**: Authorized oracles verify real-world impact of funded programs
- **Tokenized Incentives**: Automatic rewards for proposal creators, voters, and oracles based on participation and impact scores
- **Reputation Tracking**: User statistics tracking proposals created, votes cast, and reputation scores
- **Category-Based Programs**: Support for multiple initiative types (regenerative, earth-positive, circular-economy)
- **Time-Bounded Voting**: Configurable voting periods with automatic proposal finalization

## Technical Specifications

### Blockchain Platform
- **Network**: Stacks Blockchain
- **Language**: Clarity (Version 3)
- **Token Standard**: SIP-010 (Fungible Token)
- **Epoch**: Latest

### Token Details
- **Name**: CircularChain Token
- **Symbol**: CIRC
- **Decimals**: 6
- **Total Supply**: 1,000,000,000 CIRC (1 billion tokens)
- **Minimum Proposal Threshold**: 1 CIRC token

### Smart Contract Components

#### Data Structures

**Proposals Map**
- Proposer principal
- Title (256 character UTF-8)
- Description (1024 character UTF-8)
- Category (32 character ASCII)
- Funding amount
- Vote counts (for/against)
- Block height range (start/end)
- Execution status
- Impact verification status

**Votes Map**
- Proposal ID and voter principal
- Vote direction (for/against)
- Vote weight (token-weighted)

**Oracles Map**
- Authorization status
- Reputation score

**Impact Verifications Map**
- Oracle principal
- Impact score (0-100 scale)
- Verification timestamp
- Verification data (512 character UTF-8)

**User Stats Map**
- Proposals created count
- Votes cast count
- Reputation score
- Tokens staked

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity runtime packaged as a CLI
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) for testnet/mainnet deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd CircularChain
```

2. Navigate to the contract directory:
```bash
cd CircularChain_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify the contract:
```bash
clarinet check
```

5. Run tests:
```bash
clarinet test
```

## Usage Examples

### Creating a Proposal

```clarity
;; Create a regenerative agriculture proposal
(contract-call? .CircularChain create-proposal
    u"Urban Composting Initiative"
    u"Community-led composting program to reduce waste and create nutrient-rich soil for local gardens"
    "regenerative"
    u50000000 ;; 50 CIRC funding request
    u144 ;; Voting period: ~144 blocks (1 day)
)
```

### Voting on a Proposal

```clarity
;; Vote in favor of proposal #1
(contract-call? .CircularChain vote-on-proposal u1 true)

;; Vote against proposal #1
(contract-call? .CircularChain vote-on-proposal u1 false)
```

### Finalizing a Proposal

```clarity
;; Finalize proposal after voting period ends
(contract-call? .CircularChain finalize-proposal u1)
```

### Verifying Impact (Oracle Only)

```clarity
;; Submit impact verification with score and data
(contract-call? .CircularChain verify-impact
    u1
    u85 ;; Impact score (85/100)
    u"Verification: Diverted 2.5 tons of organic waste, produced 800kg compost, engaged 150 community members"
)
```

### Reading Proposal Data

```clarity
;; Get proposal details
(contract-call? .CircularChain get-proposal u1)

;; Check if proposal is active
(contract-call? .CircularChain is-proposal-active u1)

;; Get user statistics
(contract-call? .CircularChain get-user-stats 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Token Operations

```clarity
;; Check token balance
(contract-call? .CircularChain get-balance 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Transfer tokens
(contract-call? .CircularChain transfer
    u1000000 ;; 1 CIRC
    tx-sender
    'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG
    none
)
```

## Contract Functions Documentation

### Token Functions (SIP-010 Compatible)

#### Read-Only Functions

- `get-name()` - Returns token name
- `get-symbol()` - Returns token symbol
- `get-decimals()` - Returns decimal places
- `get-balance(principal)` - Returns token balance for account
- `get-total-supply()` - Returns total token supply
- `get-token-uri()` - Returns token metadata URI (currently none)

#### Public Functions

- `transfer(amount, sender, recipient, memo)` - Transfer tokens between accounts
- `mint(amount, recipient)` - Mint new tokens (owner only)

### Governance Functions

#### Public Functions

- `create-proposal(title, description, category, funding-amount, duration)` - Create a new proposal
  - Requires minimum token balance (1 CIRC)
  - Returns proposal ID
  - Updates user statistics

- `vote-on-proposal(proposal-id, vote-for)` - Cast vote on active proposal
  - Token-weighted voting (1 token = 1 vote)
  - One vote per user per proposal
  - Must vote before end-block

- `finalize-proposal(proposal-id)` - Finalize proposal after voting period
  - Can only be called after end-block
  - Determines if proposal passed (simple majority)
  - Awards 0.1 CIRC to proposer if passed

#### Read-Only Functions

- `get-proposal(proposal-id)` - Returns proposal details
- `get-vote(proposal-id, voter)` - Returns vote information
- `get-user-stats(user)` - Returns user statistics
- `get-proposal-count()` - Returns total number of proposals
- `is-proposal-active(proposal-id)` - Returns whether proposal is in voting period

### Oracle Functions

#### Public Functions

- `authorize-oracle(oracle)` - Authorize oracle (owner only)
  - Sets oracle reputation to 100

- `revoke-oracle(oracle)` - Revoke oracle authorization (owner only)
  - Sets authorization to false and reputation to 0

- `verify-impact(proposal-id, impact-score, verification-data)` - Submit impact verification
  - Only authorized oracles can verify
  - Only for executed and passed proposals
  - Awards 0.05 CIRC to oracle
  - Awards bonus to proposer based on impact score:
    - Score >= 80: 0.2 CIRC bonus
    - Score >= 50: 0.1 CIRC bonus

#### Read-Only Functions

- `get-oracle-info(oracle)` - Returns oracle authorization and reputation
- `get-impact-verification(proposal-id)` - Returns verification details

### Error Codes

- `u100` - Owner only operation
- `u101` - Resource not found
- `u102` - Unauthorized access
- `u103` - User already voted
- `u104` - Proposal voting period ended
- `u105` - Proposal still active
- `u106` - Insufficient token balance
- `u107` - Oracle not authorized
- `u108` - Invalid amount
- `u109` - Proposal did not pass

## Deployment Guide

### Local Development (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy contract:
```clarity
(contract-call? .CircularChain get-name)
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

3. Verify deployment:
```bash
clarinet deployments apply -p testnet
```

### Mainnet Deployment

1. Review and audit the contract thoroughly

2. Configure mainnet settings in `settings/Mainnet.toml`

3. Deploy with Clarinet:
```bash
clarinet deploy --mainnet
```

4. Verify contract on Stacks Explorer

## Security Notes

### Access Control

- **Contract Owner Privileges**: The contract owner has exclusive rights to:
  - Mint new tokens
  - Authorize and revoke oracles

- **Oracle Privileges**: Authorized oracles can:
  - Submit impact verifications for passed proposals
  - Receive verification rewards

### Voting Security

- **One Vote Per User**: Each address can only vote once per proposal
- **Token-Weighted**: Voting power is proportional to token balance at vote time
- **Time-Bounded**: Proposals have fixed start and end blocks to prevent manipulation
- **No Vote Changes**: Votes cannot be modified after submission

### Token Security

- **SIP-010 Compliance**: Follows standard token interface for interoperability
- **Transfer Validation**: Ensures sender authorization and non-zero amounts
- **Supply Cap**: Fixed maximum supply of 1 billion tokens

### Best Practices

1. **Proposal Creation**: Verify you have sufficient token balance before creating proposals
2. **Voting**: Review proposal details carefully before voting (votes cannot be changed)
3. **Oracle Trust**: Only authorized oracles can verify impact; choose oracles carefully
4. **Impact Verification**: Ensure proposals are executed and passed before verification
5. **Testing**: Thoroughly test all interactions on testnet before mainnet deployment

### Known Limitations

- **Simple Majority**: Proposals pass with >50% of votes for; no quorum requirement
- **No Vote Delegation**: Users must vote directly; no delegation mechanism
- **Single Oracle Verification**: Each proposal can only be verified once
- **Immutable Proposals**: Proposal details cannot be modified after creation
- **No Refunds**: Funding amounts are not enforced by the contract

### Audit Recommendations

Before mainnet deployment:
- Conduct professional smart contract audit
- Perform extensive testing with edge cases
- Implement comprehensive integration tests
- Review economic incentive structures
- Test oracle integration workflows
- Validate gas costs for all operations

## Contributing

Contributions are welcome. Please ensure:
- Code follows Clarity best practices
- All functions include appropriate assertions and error handling
- Changes are tested on devnet and testnet
- Documentation is updated accordingly

## License

This project is provided as-is for educational and demonstration purposes.

## Contact

For questions, issues, or collaboration opportunities, please open an issue in the repository.

---

Built with Clarity on Stacks for a regenerative future.
