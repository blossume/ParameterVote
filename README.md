# ParameterVote

A specialized governance system for DeFi protocol configuration and fee adjustments built on the Stacks blockchain using Clarity smart contracts.

## Overview

ParameterVote enables decentralized governance for protocol parameters, allowing stakeholders to propose and vote on configuration changes and fee adjustments. The system supports democratic decision-making for critical protocol settings while maintaining security and transparency.

## Features

- **Decentralized Governance**: Community-driven parameter adjustment through proposal and voting mechanisms
- **Multiple Parameter Types**: Support for fee rates, collateral requirements, liquidation thresholds, protocol fees, and interest rates
- **Time-Limited Voting**: 24-hour voting periods with automatic finalization
- **Majority Threshold**: 51% majority requirement for proposal passage
- **Vote Tracking**: Comprehensive tracking of voter participation and proposal history
- **Parameter Validation**: Built-in validation for parameter value ranges
- **Execution Control**: Separate proposal finalization and execution phases

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Contract Version**: 1.0.0
- **Voting Period**: 144 blocks (~24 hours)
- **Minimum Threshold**: 51% majority
- **Maximum Proposals**: 1,000 concurrent proposals

### Supported Parameters

1. **Fee Rate** (PARAM_FEE_RATE): 0-100% in basis points
2. **Minimum Collateral** (PARAM_MIN_COLLATERAL): 100-500% in basis points
3. **Liquidation Threshold** (PARAM_LIQUIDATION_THRESHOLD): 100-200% in basis points
4. **Protocol Fee** (PARAM_PROTOCOL_FEE): 0-10% in basis points
5. **Interest Rate** (PARAM_INTEREST_RATE): 0-50% in basis points

### Default Parameter Values

- Fee Rate: 2.5% (250 basis points)
- Minimum Collateral: 150% (150,000 basis points)
- Liquidation Threshold: 120% (120,000 basis points)
- Protocol Fee: 1% (100 basis points)
- Interest Rate: 5% (500 basis points)

## Installation

### Prerequisites

- Node.js (v18 or higher)
- Clarinet CLI
- Stacks wallet for deployment

### Development Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd ParameterVote
```

2. Navigate to the contract directory:
```bash
cd ParameterVote_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run tests:
```bash
npm test
```

5. Watch for changes during development:
```bash
npm run test:watch
```

## Usage Examples

### Creating a Proposal

```clarity
;; Create a proposal to change the fee rate to 3%
(contract-call? .ParameterVote create-proposal
  "Increase Fee Rate"
  "Proposal to increase the protocol fee rate from 2.5% to 3% to enhance protocol sustainability"
  u1  ;; PARAM_FEE_RATE
  u300) ;; 3% in basis points
```

### Voting on a Proposal

```clarity
;; Vote in favor of proposal #1 with 1000 tokens
(contract-call? .ParameterVote vote-on-proposal
  u1     ;; proposal-id
  true   ;; vote-for (true = yes, false = no)
  u1000) ;; vote-amount
```

### Finalizing a Proposal

```clarity
;; Finalize proposal after voting period ends
(contract-call? .ParameterVote finalize-proposal u1)
```

### Executing a Passed Proposal

```clarity
;; Execute a proposal that has passed
(contract-call? .ParameterVote execute-proposal u1)
```

## Contract Functions Documentation

### Public Functions

#### create-proposal
Creates a new parameter change proposal.

**Parameters:**
- `title` (string-ascii 64): Proposal title
- `description` (string-ascii 256): Detailed description
- `parameter-type` (uint): Type of parameter (1-5)
- `proposed-value` (uint): New parameter value

**Returns:** `(response uint uint)` - Proposal ID on success

#### vote-on-proposal
Casts a vote on an active proposal.

**Parameters:**
- `proposal-id` (uint): ID of the proposal
- `vote-for` (bool): True for yes, false for no
- `vote-amount` (uint): Number of tokens to vote with

**Returns:** `(response bool uint)` - Success status

#### finalize-proposal
Finalizes a proposal after the voting period ends.

**Parameters:**
- `proposal-id` (uint): ID of the proposal to finalize

**Returns:** `(response bool uint)` - Success status

#### execute-proposal
Executes a proposal that has passed voting.

**Parameters:**
- `proposal-id` (uint): ID of the proposal to execute

**Returns:** `(response bool uint)` - Success status

#### update-min-proposal-threshold
Updates the minimum threshold for creating proposals (owner only).

**Parameters:**
- `new-threshold` (uint): New minimum token threshold

**Returns:** `(response bool uint)` - Success status

### Read-Only Functions

#### get-proposal
Retrieves proposal details by ID.

#### get-parameter-value
Gets the current value of a protocol parameter.

#### get-vote
Retrieves vote details for a specific voter and proposal.

#### get-voter-stats
Gets participation statistics for a voter.

#### get-proposal-counter
Returns the current proposal counter.

#### is-proposal-active
Checks if a proposal is currently active.

#### get-all-parameters
Returns all current parameter values.

#### get-voting-power
Gets the voting power of a principal (placeholder for governance token integration).

## Deployment Guide

### Local Development

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .ParameterVote get-all-parameters)
```

### Testnet Deployment

1. Configure Clarinet.toml for testnet
2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

### Mainnet Deployment

1. Configure production settings
2. Deploy with proper governance token integration
3. Set up monitoring and alerting

## Security Notes

### Important Considerations

1. **Governance Token Integration**: The current implementation uses placeholder voting power. Production deployment requires integration with a governance token contract.

2. **Parameter Validation**: All parameter changes are validated against predefined ranges to prevent malicious or erroneous configurations.

3. **Time Locks**: The separate finalization and execution phases provide time for community review of passed proposals.

4. **Access Controls**: Administrative functions are restricted to the contract owner.

5. **Vote Integrity**: The system prevents double voting and ensures votes can only be cast during active voting periods.

### Recommended Security Practices

- Conduct thorough security audits before mainnet deployment
- Implement multi-signature controls for administrative functions
- Set up monitoring for large parameter changes
- Consider implementing emergency pause functionality
- Establish clear governance processes and documentation

### Known Limitations

- Placeholder governance token integration needs production implementation
- No emergency override mechanism for critical parameter fixes
- Fixed voting periods may not suit all governance scenarios
- Limited to predefined parameter types

## Error Codes

- `ERR_UNAUTHORIZED (u1)`: Caller not authorized for this action
- `ERR_PROPOSAL_NOT_FOUND (u2)`: Proposal does not exist
- `ERR_ALREADY_VOTED (u3)`: User has already voted on this proposal
- `ERR_VOTING_ENDED (u4)`: Voting period has ended
- `ERR_PROPOSAL_EXPIRED (u5)`: Proposal has expired
- `ERR_INSUFFICIENT_THRESHOLD (u6)`: Proposal did not meet voting threshold
- `ERR_INVALID_PARAMETER (u7)`: Invalid parameter type specified
- `ERR_PROPOSAL_ALREADY_EXECUTED (u8)`: Proposal has already been executed
- `ERR_VOTING_PERIOD_NOT_ENDED (u9)`: Voting period has not yet ended

## License

ISC

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Ensure all tests pass
6. Submit a pull request

## Support

For questions, issues, or contributions, please open an issue in the repository or contact the development team.