# Digital Game Asset Token Contract

## Overview

A comprehensive NFT (Non-Fungible Token) smart contract implementation built on the Stacks blockchain using Clarity. This contract manages unique in-game digital assets with full metadata support, flexible transfer mechanisms, granular approval controls, and batch minting capabilities designed specifically for game developers.

## Features

- **NFT Minting**: Single and batch minting capabilities for creating unique game assets
- **Metadata Management**: Comprehensive metadata storage including asset name, description, visual URI, rarity tier, and custom attributes
- **Transfer System**: Secure transfer mechanism with authorization checks
- **Approval Controls**: 
  - Single token approvals for specific assets
  - Operator approvals for managing all tokens on behalf of an owner
- **URI Management**: Collection-level and individual token-level URI support
- **Token Burning**: Authorized burning of game assets
- **Marketplace Compatibility**: Functions designed to integrate with NFT marketplaces

## Contract Architecture

### Non-Fungible Token Definition

```clarity
(define-non-fungible-token digital-game-asset uint)
```

Each token is uniquely identified by an unsigned integer (uint).

### Error Constants

| Error Code | Description |
|------------|-------------|
| ERR-OWNER-ONLY (u100) | Action restricted to contract administrator |
| ERR-NOT-TOKEN-OWNER (u101) | Caller is not the token owner |
| ERR-TOKEN-NOT-FOUND (u102) | Token does not exist |
| ERR-SENDER-EQUALS-RECIPIENT (u103) | Sender and recipient cannot be the same |
| ERR-UNAUTHORIZED-ACCESS (u104) | Caller lacks authorization |
| ERR-TOKEN-ALREADY-EXISTS (u105) | Token ID already minted |
| ERR-INVALID-METADATA (u106) | Metadata validation failed |
| ERR-INVALID-URI (u107) | URI validation failed |
| ERR-INVALID-RECIPIENT (u108) | Invalid recipient address |
| ERR-MINT-FAILED (u999) | Minting operation failed |

## Data Structures

### Token Metadata

```clarity
{
  asset-name: (string-utf8 64),
  asset-description: (string-utf8 256),
  visual-uri: (string-utf8 256),
  rarity-tier: (string-ascii 16),
  custom-attributes: (string-utf8 1024)
}
```

## Public Functions

### Minting Functions

#### mint-game-asset

Mints a single new game asset to a specified recipient.

**Parameters:**
- `recipient-principal`: The principal receiving the asset
- `asset-metadata`: Metadata object containing asset details

**Returns:** `(ok uint)` with the new token ID, or an error

**Restrictions:** Contract administrator only

**Example:**
```clarity
(contract-call? .digital-game-asset mint-game-asset
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
  {
    asset-name: u"Legendary Sword",
    asset-description: u"A powerful blade forged in ancient fires",
    visual-uri: u"ipfs://QmXxxx...",
    rarity-tier: "legendary",
    custom-attributes: u"{\"attack\": 150, \"durability\": 100}"
  }
)
```

#### mint-asset-batch

Mints multiple assets in a single transaction (up to 25 tokens).

**Parameters:**
- `recipient-list`: List of recipient principals (max 25)
- `metadata-list`: List of metadata objects (max 25)

**Returns:** `(ok uint)` with count of minted tokens, or an error

**Restrictions:** Contract administrator only

### Transfer Functions

#### transfer-asset

Transfers a token from one principal to another.

**Parameters:**
- `token-identifier`: The token ID to transfer
- `sending-principal`: Current owner
- `receiving-principal`: New owner

**Returns:** `(ok true)` or an error

**Authorization:** Token owner, approved principal, or authorized operator

#### execute-transfer

Marketplace-compatible transfer function with identical behavior to transfer-asset.

### Approval Functions

#### grant-token-approval

Grants approval to a specific principal to manage a single token.

**Parameters:**
- `token-identifier`: The token ID
- `authorized-principal`: Principal receiving approval

**Returns:** `(ok true)` or an error

**Restrictions:** Token owner only

#### configure-operator-approval

Sets operator approval for all tokens owned by the caller.

**Parameters:**
- `operator-principal`: The operator principal
- `approval-status`: Boolean approval status

**Returns:** `(ok true)` or an error

### Management Functions

#### burn-game-asset

Burns (destroys) a token permanently.

**Parameters:**
- `token-identifier`: The token ID to burn

**Returns:** `(ok true)` or an error

**Authorization:** Token owner or authorized operator

#### update-collection-uri

Updates the collection-level metadata URI.

**Parameters:**
- `new-uri`: New URI string (max 256 characters)

**Returns:** `(ok true)` or an error

**Restrictions:** Contract administrator only

#### update-token-uri

Updates the URI for a specific token.

**Parameters:**
- `token-identifier`: The token ID
- `new-uri`: New URI string (max 256 characters)

**Returns:** `(ok true)` or an error

**Restrictions:** Contract administrator only

#### update-asset-metadata

Updates the metadata for a specific token.

**Parameters:**
- `token-identifier`: The token ID
- `updated-metadata`: New metadata object

**Returns:** `(ok true)` or an error

**Restrictions:** Contract administrator only

## Read-Only Functions

| Function | Description | Returns |
|----------|-------------|---------|
| `get-current-supply` | Returns total number of minted tokens | uint |
| `get-individual-token-uri` | Returns URI for specific token | (optional string-utf8) |
| `get-token-owner` | Returns owner of a token | (optional principal) |
| `get-asset-metadata` | Returns metadata for a token | (optional metadata) |
| `does-token-exist` | Checks if token exists | bool |
| `get-collection-uri` | Returns collection metadata URI | (optional string-utf8) |
| `verify-ownership` | Verifies if principal owns token | bool |
| `check-operator-approval-status` | Checks operator approval | bool |
| `get-total-minted` | Returns total minted count | uint |

## Authorization System

The contract implements a three-tier authorization system:

1. **Direct Ownership**: Token owners have full control over their tokens
2. **Single Token Approval**: Owners can approve specific principals for individual tokens
3. **Operator Approval**: Owners can approve operators to manage all their tokens

## Events and Notifications

The contract emits print events for:

- Asset minting
- Token approval grants
- Operator approval configuration

These events can be monitored for indexing and off-chain tracking.

## Integration Guide

### For Game Developers

1. Deploy the contract to Stacks blockchain
2. Use `mint-game-asset` or `mint-asset-batch` to create in-game assets
3. Set collection URI with game asset metadata
4. Update individual token URIs as needed for dynamic assets

### For Marketplace Integration

1. Use `verify-ownership` to confirm ownership before transactions
2. Implement `execute-transfer` for marketplace transfers
3. Monitor approval functions for marketplace authorization
4. Query metadata using `get-asset-metadata` for display