# Membership NFT Smart Contract

A robust, SIP-009 compliant NFT smart contract built on the Stacks blockchain using Clarity, designed specifically for membership tokens with tiered access systems.

## Overview

This smart contract enables organizations to create and manage membership NFTs with different tiers, expiration dates, and benefit structures. Each NFT represents a membership with specific privileges and time-limited access.

## Key Features

### Core NFT Functionality
- **SIP-009 Compliance**: Full compatibility with Stacks NFT standard
- **Mint & Transfer**: Create and transfer membership tokens
- **Ownership Tracking**: Secure ownership and balance management
- **Approval System**: Delegated transfer permissions

### Membership-Specific Features
- **Tiered System**: Bronze, Silver, and Gold membership levels
- **Expiration Management**: Time-based membership validity
- **Renewal System**: Extend membership duration
- **Benefit Tracking**: Store membership perks on-chain
- **Supply Control**: Limited supply per tier

### Security & Administration
- **Input Validation**: Comprehensive validation for all user inputs
- **Access Control**: Role-based permissions (owner vs users)
- **Emergency Controls**: Toggle mint/transfer capabilities
- **Burn Mechanism**: Remove expired memberships

## Contract Architecture

### Data Structures

**Token Metadata**
```clarity
{
    name: (string-ascii 64),
    description: (string-ascii 256),
    tier: (string-ascii 32),
    expiry: uint,
    benefits: (list 5 (string-ascii 64))
}
```

**Membership Tiers**
```clarity
{
    price: uint,
    duration: uint,
    max-supply: uint,
    current-supply: uint,
    benefits: (list 5 (string-ascii 64))
}
```

### Default Tiers

| Tier | Price | Duration (blocks) | Max Supply | Benefits |
|------|-------|------------------|------------|----------|
| BRONZE | 100 | 4,320 | 1,000 | Basic Access, Email Support |
| SILVER | 250 | 8,640 | 500 | Priority Access, Phone Support, Monthly Report |
| GOLD | 500 | 17,280 | 100 | VIP Access, 24/7 Support, Weekly Report, Exclusive Events |

## Core Functions

### Public Read Functions
- `get-last-token-id()` - Returns the latest minted token ID
- `get-token-uri(uint)` - Returns metadata URI for a token
- `get-owner(uint)` - Returns owner of a specific token
- `get-balance(principal)` - Returns NFT balance for an address
- `is-membership-valid(uint)` - Checks if membership is still active
- `get-tier-info(string-ascii)` - Returns tier configuration

### Public Write Functions
- `mint(principal, string-ascii, string-ascii, string-ascii)` - Create new membership NFT
- `transfer(uint, principal, principal)` - Transfer token between addresses
- `approve(uint, principal)` - Approve address for token transfer
- `renew-membership(uint)` - Extend membership duration
- `burn(uint)` - Remove expired membership token

### Admin Functions (Owner Only)
- `initialize-tiers()` - Set up default membership tiers
- `create-tier(...)` - Create custom membership tier
- `set-base-uri(string-ascii)` - Update metadata base URI
- `set-mint-enabled(bool)` - Toggle minting capability
- `set-transfer-enabled(bool)` - Toggle transfer capability

## Usage Examples

### Deploying and Initializing
1. Deploy the contract to Stacks blockchain
2. Call `initialize-tiers()` to set up default membership levels
3. Optionally call `create-tier()` to add custom tiers

### Minting Memberships
```clarity
(contract-call? .membership-nft mint 'SP1ABC...XYZ "GOLD" "Premium Member" "VIP access membership")
```

### Checking Membership Status
```clarity
(contract-call? .membership-nft is-membership-valid u1)
```

### Renewing Membership
```clarity
(contract-call? .membership-nft renew-membership u1)
```

## Security Features

### Input Validation
- Principal address validation
- String length and format checks
- Numeric range validation
- Prevents common attack vectors

### Access Controls
- Contract owner privileges for admin functions
- Token owner validation for transfers and approvals
- Membership validity checks for renewals

### Emergency Features
- Mint/transfer toggle switches
- Expired membership cleanup via burn function
- Comprehensive error handling

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 400 | ERR-INVALID-USER | Invalid user input |
| 402 | ERR-INSUFFICIENT-BALANCE | Insufficient balance or supply |
| 403 | ERR-NOT-AUTHORIZED | Unauthorized access |
| 404 | ERR-NOT-FOUND | Token or resource not found |
| 409 | ERR-ALREADY-EXISTS | Resource already exists |
| 410 | ERR-METADATA-FROZEN | Metadata cannot be modified |
| 411 | ERR-TRANSFER-DISABLED | Transfers are disabled |
| 412 | ERR-INVALID-INPUT | Invalid input parameters |

## Technical Specifications

- **Language**: Clarity
- **Blockchain**: Stacks
- **Standard**: SIP-009 NFT
- **Contract Size**: <300 lines
- **Gas Optimized**: Efficient data structures and operations

## Integration

This contract can be integrated with:
- Web applications via Stacks.js
- Mobile apps using Stacks mobile SDKs
- Other smart contracts through contract calls
- Marketplace platforms supporting SIP-009

## Development Notes

- All functions include comprehensive error handling
- Input validation prevents malicious attacks
- Modular design allows easy customization
- Event logging for off-chain monitoring
- Optimized for gas efficiency
