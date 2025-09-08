# Multi-Layer Naming System (MLNS)

A comprehensive decentralized naming service built for the Stacks blockchain ecosystem, providing ENS-like functionality with multi-layer domain management capabilities.

## Features

### Core Naming System
- **Domain Registration**: Register human-readable names mapped to Stacks addresses
- **Name Resolution**: Forward and reverse DNS resolution capabilities  
- **Expiration Management**: Configurable registration periods with renewal functionality
- **Transfer System**: Secure ownership transfers with authorization controls

### Advanced Features
- **Subdomain Support**: Create unlimited subdomains under owned domains
- **Multi-Record Resolver**: Support for multiple DNS record types (A, CNAME, TXT, etc.)
- **Primary Name Service**: Set primary names for reverse address resolution
- **Operator Authorization**: Delegate management permissions to trusted operators
- **Dynamic Pricing**: Length-based pricing with premium rates for short names

### Security & Governance
- **Ownership Verification**: Cryptographic proof of name ownership
- **Grace Period**: Protection against accidental expirations
- **Administrative Controls**: Owner-only functions for system parameters
- **Authorization Framework**: Granular permission system

## Architecture

### Smart Contract Structure

```
Multi-Layer-Naming-System/
├── contracts/
│   └── mlns.clar                 # Main naming system contract
├── tests/
│   ├── mlns_test.ts             # Comprehensive test suite
│   └── integration_tests.ts      # Integration tests
├── docs/
│   ├── API.md                   # API documentation
│   └── DEPLOYMENT.md            # Deployment guide
└── README.md                    # This file
```

### Data Models

#### Names Registry
```clarity
{
  owner: principal,           # Name owner address
  resolver: (optional principal), # Resolver contract
  registered-at: uint,        # Registration block height
  expires-at: uint,          # Expiration block height
  renewal-count: uint        # Number of renewals
}
```

#### Resolver Records
```clarity
{
  name: string-ascii,         # Associated domain name
  is-active: bool,           # Resolver status
  records: list             # DNS records array
}
```

## Quick Start

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) for development and testing
- [Stacks CLI](https://docs.stacks.co/docs/write-smart-contracts/cli-wallet-quickstart) for deployment
- Node.js 16+ for running tests

### Installation

1. **Clone the repository**
   ```bash
   git clone https://github.com/umehjesse111/Multi-Layer-Naming-System.git
   cd Multi-Layer-Naming-System
   ```

2. **Install dependencies**
   ```bash
   clarinet install
   npm install
   ```

3. **Run tests**
   ```bash
   clarinet test
   ```

### Basic Usage

#### Register a Name
```clarity
(contract-call? .mlns register-name "alice" tx-sender)
```

#### Set DNS Records
```clarity
(contract-call? .mlns set-records "alice" 
  (list 
    { record-type: "A", value: "192.168.1.1" }
    { record-type: "CNAME", value: "alice.example.com" }
  )
)
```

#### Transfer Ownership
```clarity
(contract-call? .mlns transfer-name "alice" 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

#### Create Subdomain
```clarity
(contract-call? .mlns create-subdomain "alice" "blog" tx-sender)
```

## API Reference

### Core Functions

#### `register-name(name, owner) -> (response bool uint)`
Registers a new name with the specified owner.

**Parameters:**
- `name` (string-ascii 64): The name to register (3-64 characters)
- `owner` (principal): The address that will own the name

**Returns:** Success boolean or error code

#### `renew-name(name) -> (response bool uint)`
Extends the registration period of an existing name.

**Parameters:**
- `name` (string-ascii 64): The name to renew

**Requirements:** Caller must be authorized for the name

#### `transfer-name(name, new-owner) -> (response bool uint)`
Transfers ownership of a name to a new address.

**Parameters:**
- `name` (string-ascii 64): The name to transfer
- `new-owner` (principal): The new owner address

#### `set-resolver(name, resolver) -> (response bool uint)`
Sets a resolver contract for a name.

**Parameters:**
- `name` (string-ascii 64): The name to set resolver for
- `resolver` (principal): The resolver contract address

#### `set-records(name, records) -> (response bool uint)`
Sets DNS records for a name through its resolver.

**Parameters:**
- `name` (string-ascii 64): The target name
- `records` (list): Array of record objects with type and value

### Query Functions

#### `get-name-info(name) -> (optional registration)`
Returns complete registration information for a name.

#### `get-primary-name(owner) -> (optional string-ascii)`
Gets the primary name set for an address (reverse resolution).

#### `is-available(name) -> bool`
Checks if a name is available for registration.

#### `get-registration-cost(name) -> uint`
Calculates the registration cost based on name length.

## Pricing Structure

| Name Length | Price (STX) | Category |
|-------------|-------------|----------|
| 3 characters | 10.0 | Premium |
| 4 characters | 5.0 | Premium |
| 5+ characters | 1.0 | Standard |

**Renewal Fee:** 0.5 STX (flat rate)

## Time Periods

- **Registration Period:** ~1 year (52,560 blocks)
- **Grace Period:** ~30 days (2,628 blocks)
- **Block Time:** ~10 minutes (Stacks average)

## Security Features

### Authorization System
- **Owner Control**: Full management rights for name owners
- **Operator Delegation**: Granular permission system
- **Expiration Protection**: Grace period prevents accidental loss

### Error Handling
```clarity
err-owner-only (u100)        # Owner-only function called by non-owner
err-not-authorized (u101)    # Unauthorized operation attempt
err-name-not-found (u102)    # Name doesn't exist
err-name-already-exists (u103) # Name already registered
err-invalid-name (u104)      # Invalid name format
err-insufficient-payment (u105) # Payment below required amount
err-name-expired (u106)      # Operation on expired name
err-resolver-not-found (u107) # Resolver not found
```
