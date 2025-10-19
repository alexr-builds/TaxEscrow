# TaxEscrow

A multi-signature wallet smart contract for tax dispute funds requiring approval from both taxpayer and IRS agent before release. Built on the Stacks blockchain using Clarity smart contract language.

## Overview

TaxEscrow provides a secure, transparent mechanism for managing disputed tax funds through a multi-signature escrow system. The contract ensures that funds can only be released when both parties (taxpayer and IRS agent) provide explicit approval, creating a trustless arbitration system for tax dispute resolution.

## Features

- **Multi-Signature Approval System**: Requires approval from both taxpayer and IRS agent before fund release
- **Escrow Management**: Create, track, and manage multiple escrow accounts
- **Approval Revocation**: Parties can revoke their approval before funds are released
- **User-Centric Tracking**: Each user can query all escrows they are involved in
- **Transparent State Management**: All escrow states and approvals are publicly verifiable
- **Security-First Design**: Built-in guards against unauthorized access and double-spending
- **Immutable Audit Trail**: All escrow creation and approval actions recorded on-chain

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity 2
- **Epoch**: 2.5
- **Version**: 1.0.0

### Contract Architecture

The contract uses the following data structures:

- **Escrows Map**: Stores escrow details indexed by unique ID
- **User Escrows Map**: Maps user principals to their associated escrow IDs (max 100 per user)
- **Escrow Nonce**: Auto-incrementing counter for unique escrow IDs

### Escrow Data Structure

```clarity
{
    taxpayer: principal,
    irs-agent: principal,
    amount: uint,
    taxpayer-approved: bool,
    irs-agent-approved: bool,
    released: bool,
    created-at: uint
}
```

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.0.0 or higher
- [Node.js](https://nodejs.org/) v14 or higher (optional, for testing)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd TaxEscrow
```

2. Navigate to the contract directory:
```bash
cd TaxEscrow_contract
```

3. Verify the installation:
```bash
clarinet check
```

4. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Creating an Escrow

```clarity
;; Create an escrow with 1000 microSTX
(contract-call? .TaxEscrow create-escrow
    'ST1TAXPAYER123... ;; taxpayer address
    'ST1IRSAGENT456... ;; IRS agent address
    u1000000)          ;; amount in microSTX
```

### Approving Release (Taxpayer)

```clarity
;; Taxpayer approves escrow ID 0
(contract-call? .TaxEscrow taxpayer-approve u0)
```

### Approving Release (IRS Agent)

```clarity
;; IRS agent approves escrow ID 0
(contract-call? .TaxEscrow irs-agent-approve u0)
```

### Releasing Funds

```clarity
;; Release funds after both parties approve
;; Can be called by anyone once both approvals are in place
(contract-call? .TaxEscrow release-funds u0)
```

### Revoking Approval

```clarity
;; Taxpayer revokes their approval
(contract-call? .TaxEscrow taxpayer-revoke u0)

;; IRS agent revokes their approval
(contract-call? .TaxEscrow irs-agent-revoke u0)
```

### Querying Escrow Information

```clarity
;; Get escrow details
(contract-call? .TaxEscrow get-escrow u0)

;; Get all escrows for a user
(contract-call? .TaxEscrow get-user-escrows 'ST1TAXPAYER123...)

;; Check if escrow is fully approved
(contract-call? .TaxEscrow is-fully-approved u0)

;; Get current escrow count
(contract-call? .TaxEscrow get-escrow-nonce)
```

## Contract Functions Documentation

### Public Functions

#### `create-escrow`

Creates a new escrow account and transfers STX to the contract.

**Parameters:**
- `taxpayer` (principal): Address of the taxpayer
- `irs-agent` (principal): Address of the IRS agent
- `amount` (uint): Amount of STX to escrow (in microSTX)

**Returns:** `(ok uint)` - The escrow ID

**Errors:**
- `err-invalid-amount (u106)`: Amount must be greater than 0
- `err-insufficient-funds (u107)`: Sender has insufficient STX balance

#### `taxpayer-approve`

Taxpayer approves the release of escrowed funds.

**Parameters:**
- `escrow-id` (uint): ID of the escrow to approve

**Returns:** `(ok true)`

**Errors:**
- `err-escrow-not-found (u102)`: Escrow ID does not exist
- `err-not-authorized (u101)`: Caller is not the taxpayer
- `err-already-released (u105)`: Funds already released
- `err-already-approved (u103)`: Taxpayer already approved

#### `irs-agent-approve`

IRS agent approves the release of escrowed funds.

**Parameters:**
- `escrow-id` (uint): ID of the escrow to approve

**Returns:** `(ok true)`

**Errors:**
- `err-escrow-not-found (u102)`: Escrow ID does not exist
- `err-not-authorized (u101)`: Caller is not the IRS agent
- `err-already-released (u105)`: Funds already released
- `err-already-approved (u103)`: IRS agent already approved

#### `release-funds`

Releases escrowed funds to the taxpayer. Can be called by anyone once both approvals are obtained.

**Parameters:**
- `escrow-id` (uint): ID of the escrow to release

**Returns:** `(ok true)`

**Errors:**
- `err-escrow-not-found (u102)`: Escrow ID does not exist
- `err-already-released (u105)`: Funds already released
- `err-insufficient-approvals (u104)`: Missing one or both approvals

#### `taxpayer-revoke`

Taxpayer revokes their approval (before release).

**Parameters:**
- `escrow-id` (uint): ID of the escrow

**Returns:** `(ok true)`

**Errors:**
- `err-escrow-not-found (u102)`: Escrow ID does not exist
- `err-not-authorized (u101)`: Caller is not the taxpayer or approval not granted
- `err-already-released (u105)`: Funds already released

#### `irs-agent-revoke`

IRS agent revokes their approval (before release).

**Parameters:**
- `escrow-id` (uint): ID of the escrow

**Returns:** `(ok true)`

**Errors:**
- `err-escrow-not-found (u102)`: Escrow ID does not exist
- `err-not-authorized (u101)`: Caller is not the IRS agent or approval not granted
- `err-already-released (u105)`: Funds already released

### Read-Only Functions

#### `get-escrow`

Retrieves complete escrow information.

**Parameters:**
- `escrow-id` (uint): ID of the escrow

**Returns:** `(optional {...})` - Escrow data or none if not found

#### `get-user-escrows`

Returns list of all escrow IDs associated with a user.

**Parameters:**
- `user` (principal): User address

**Returns:** `(list 100 uint)` - List of escrow IDs

#### `get-escrow-nonce`

Returns the current escrow counter (next escrow ID).

**Parameters:** None

**Returns:** `uint` - Current nonce value

#### `is-fully-approved`

Checks if an escrow has both required approvals.

**Parameters:**
- `escrow-id` (uint): ID of the escrow

**Returns:** `bool` - True if both parties approved, false otherwise

## Deployment Guide

### Local Development (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy and interact with the contract in the REPL environment.

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply -p deployments/default.testnet-plan.yaml
```

### Mainnet Deployment

1. Review and audit the contract thoroughly

2. Configure mainnet settings in `settings/Mainnet.toml`

3. Deploy using Clarinet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

Note: Ensure you have sufficient STX for deployment costs and thoroughly test on testnet before mainnet deployment.

## Error Codes

| Code | Error | Description |
|------|-------|-------------|
| u100 | err-owner-only | Action restricted to contract owner |
| u101 | err-not-authorized | Caller not authorized for this action |
| u102 | err-escrow-not-found | Escrow ID does not exist |
| u103 | err-already-approved | Party has already approved |
| u104 | err-insufficient-approvals | Missing required approvals |
| u105 | err-already-released | Funds already released |
| u106 | err-invalid-amount | Invalid amount specified |
| u107 | err-insufficient-funds | Insufficient funds for operation |
| u108 | err-escrow-exists | Escrow already exists |

## Security Notes

### Security Features

- **Authorization Checks**: All sensitive functions verify caller identity
- **State Validation**: Prevents double-approval and double-release
- **Amount Validation**: Ensures positive amounts for escrow creation
- **Immutable Records**: Released escrows cannot be modified
- **Access Control**: Only authorized parties can approve/revoke

### Best Practices

1. **Verify Addresses**: Always verify taxpayer and IRS agent addresses before creating escrows
2. **Amount Accuracy**: Use microSTX (1 STX = 1,000,000 microSTX) for precise amounts
3. **Approval Coordination**: Coordinate with both parties before release
4. **Monitor State**: Check escrow state before operations
5. **Test Thoroughly**: Test all workflows on testnet before mainnet deployment

### Known Limitations

- Maximum 100 escrows per user (defined by list size limit)
- No automatic refund mechanism (requires manual implementation)
- No timeout/expiration functionality
- Anyone can call `release-funds` once approvals are in place
- No partial release functionality

### Audit Recommendations

Before production use:
- Conduct formal security audit
- Perform comprehensive integration testing
- Review all edge cases
- Test approval/revocation workflows
- Validate STX transfer mechanisms
- Consider implementing time-locks or deadlines

## License

[Specify your license here]

## Contributing

[Add contribution guidelines if applicable]

## Support

[Add contact information or support channels]

## Acknowledgments

Built with Clarity on the Stacks blockchain.
