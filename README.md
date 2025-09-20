# ShareholderChain

ShareholderChain is a decentralized platform for investor voting rights and proxy delegation built on the Stacks blockchain using Clarity smart contracts. The platform enables transparent shareholder management, proposal creation, voting mechanisms, and proxy delegation for decentralized governance.

## Features

- **Shareholder Registration**: Register as a shareholder with initial shares allocation
- **Share Transfer**: Transfer shares between registered shareholders
- **Proposal Creation**: Create voting proposals with customizable voting duration
- **Decentralized Voting**: Vote on proposals with voting power proportional to share ownership
- **Proxy Delegation**: Delegate voting rights to trusted representatives
- **Transparent Governance**: All votes and proposals are recorded on-chain for transparency
- **Proposal Management**: Automatic proposal closure after voting period ends
- **Voting Power Calculation**: Effective voting power based on share ownership

## Technical Specifications

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity 2.5
- **Contract Version**: 1.0.0
- **Epoch**: 2.5
- **Testing Framework**: Vitest with Clarinet SDK

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) CLI tool
- Node.js (version 16 or higher)
- npm or yarn package manager

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd ShareholderChain
```

2. Navigate to the contract directory:
```bash
cd ShareholderChain_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run tests:
```bash
npm test
```

5. Start Clarinet console for interactive testing:
```bash
clarinet console
```

## Usage Examples

### Registering as a Shareholder

```clarity
;; Register with 100 shares
(contract-call? .ShareholderChain register-shareholder u100)
```

### Creating a Proposal

```clarity
;; Create a proposal with 1000 block voting duration
(contract-call? .ShareholderChain create-proposal
  "Increase Marketing Budget"
  "Proposal to increase marketing budget by 20% for Q2"
  u1000)
```

### Voting on a Proposal

```clarity
;; Vote YES on proposal ID 1
(contract-call? .ShareholderChain vote-on-proposal u1 true)

;; Vote NO on proposal ID 1
(contract-call? .ShareholderChain vote-on-proposal u1 false)
```

### Delegating Voting Rights

```clarity
;; Delegate voting rights to another address
(contract-call? .ShareholderChain delegate-voting-rights 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Transferring Shares

```clarity
;; Transfer 50 shares to another shareholder
(contract-call? .ShareholderChain transfer-shares 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 u50)
```

## Contract Functions Documentation

### Public Functions

#### `register-shareholder (shares uint)`
Registers the caller as a shareholder with the specified number of shares.
- **Parameters**: `shares` - Number of shares to register
- **Returns**: `(ok uint)` - Number of shares registered
- **Errors**: `ERR_INVALID_SHARES` if shares is 0

#### `transfer-shares (to principal) (amount uint)`
Transfers shares from the caller to another address.
- **Parameters**:
  - `to` - Recipient's principal address
  - `amount` - Number of shares to transfer
- **Returns**: `(ok uint)` - Number of shares transferred
- **Errors**: `ERR_INSUFFICIENT_SHARES`, `ERR_INVALID_SHARES`

#### `create-proposal (title string-ascii) (description string-ascii) (voting-duration uint)`
Creates a new voting proposal.
- **Parameters**:
  - `title` - Proposal title (max 100 characters)
  - `description` - Proposal description (max 500 characters)
  - `voting-duration` - Duration in blocks for voting period
- **Returns**: `(ok uint)` - Proposal ID
- **Errors**: `ERR_NOT_SHAREHOLDER`, `ERR_INVALID_SHARES`

#### `delegate-voting-rights (delegate principal)`
Delegates voting rights to another address.
- **Parameters**: `delegate` - Address to delegate voting rights to
- **Returns**: `(ok principal)` - Delegate address
- **Errors**: `ERR_NOT_SHAREHOLDER`, `ERR_INVALID_PROXY`

#### `revoke-delegation ()`
Revokes previously delegated voting rights.
- **Returns**: `(ok bool)` - Success status
- **Errors**: `ERR_NOT_SHAREHOLDER`

#### `vote-on-proposal (proposal-id uint) (vote bool)`
Casts a vote on a proposal.
- **Parameters**:
  - `proposal-id` - ID of the proposal to vote on
  - `vote` - true for YES, false for NO
- **Returns**: `(ok uint)` - Voting power used
- **Errors**: `ERR_PROPOSAL_NOT_FOUND`, `ERR_VOTING_CLOSED`, `ERR_ALREADY_VOTED`, `ERR_NOT_SHAREHOLDER`

#### `close-proposal (proposal-id uint)`
Closes a proposal after voting period ends.
- **Parameters**: `proposal-id` - ID of the proposal to close
- **Returns**: `(ok bool)` - Success status
- **Errors**: `ERR_PROPOSAL_NOT_FOUND`, `ERR_VOTING_CLOSED`, `ERR_PROPOSAL_ACTIVE`

### Read-Only Functions

#### `get-shareholder (shareholder principal)`
Returns shareholder information including shares, join date, and active status.

#### `get-shareholder-shares (shareholder principal)`
Returns the number of shares owned by a shareholder.

#### `get-proposal (proposal-id uint)`
Returns complete proposal information including vote counts and status.

#### `get-vote (proposal-id uint) (voter principal)`
Returns vote information for a specific voter on a proposal.

#### `get-proxy-delegate (delegator principal)`
Returns the current proxy delegate for a shareholder.

#### `get-effective-voting-power (voter principal)`
Returns the effective voting power of an address.

#### `get-total-shares ()`
Returns the total number of shares in the system.

#### `proposal-passed (proposal-id uint)`
Returns whether a proposal passed (more YES than NO votes).

#### `has-delegated (delegator principal)`
Returns whether an address has delegated their voting rights.

## Deployment Guide

### Local Development

1. Start Clarinet development environment:
```bash
clarinet integrate
```

2. Deploy to local testnet:
```bash
clarinet deploy --devnet
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`
2. Deploy to testnet:
```bash
clarinet deploy --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`
2. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

## Security Notes

### Access Control
- Only registered shareholders can create proposals and vote
- Share transfers require sufficient balance validation
- Proxy delegation prevents self-delegation

### Voting Integrity
- Double voting prevention through vote tracking
- Time-based voting periods with automatic closure
- Immutable vote records on-chain

### Data Validation
- Input validation for all parameters
- Range checks for share amounts and voting durations
- Principal address validation for transfers and delegation

### Known Limitations
- Proxy voting power aggregation is simplified in current implementation
- No minimum quorum requirements for proposal passage
- Share dilution not automatically handled for existing shareholders

### Audit Recommendations
- Conduct thorough testing before mainnet deployment
- Review proxy delegation logic for complex scenarios
- Consider implementing additional governance safeguards
- Validate all edge cases in share transfer logic

## Testing

Run the test suite:
```bash
npm test
```

Run tests with coverage:
```bash
npm run test:report
```

Watch mode for development:
```bash
npm run test:watch
```

## License

This project is licensed under the ISC License.

## Contributing

Contributions are welcome! Please ensure all tests pass and follow the existing code style.

## Support

For questions and support, please open an issue in the repository.