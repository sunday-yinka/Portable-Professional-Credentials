# Portable Professional Credentials Smart Contract

A decentralized system for issuing, managing, and verifying professional credentials on the Stacks blockchain using Clarity smart contracts.

## Overview

This smart contract enables organizations to issue tamper-proof, verifiable professional credentials (certificates, licenses, badges, etc.) that holders can carry across platforms. It implements a complete credential lifecycle with issuer authorization, credential verification, endorsements, and transfer capabilities.

## Features

### 🎓 Core Functionality
- **Issue Credentials**: Authorized issuers can create credentials with metadata, expiry dates, and URIs
- **Revoke Credentials**: Issuers and contract owner can revoke invalid credentials
- **Transfer Credentials**: Holders can transfer credentials to other principals
- **Verify Credentials**: Anyone can verify credential validity and authenticity
- **Endorse Credentials**: Users can endorse credentials with testimonials

### 🔐 Authorization System
- **Issuer Registration**: Organizations register to become credential issuers
- **Approval Workflow**: Contract owner approves legitimate issuers
- **Track Issuer Activity**: Monitor credentials issued per organization

### 📊 Data Tracking
- **Holder Portfolio**: Track multiple credentials per holder with indexing
- **Verification Logs**: Record all verification attempts with timestamps
- **Endorsement Counts**: Track peer endorsements per credential
- **Issuer Statistics**: Monitor issuer performance and activity

## Contract Structure

### Constants
```clarity
err-owner-only (u100)      - Unauthorized owner action
err-not-found (u101)       - Resource not found
err-unauthorized (u102)    - Unauthorized action
err-already-exists (u103)  - Duplicate entry
err-expired (u104)         - Credential expired
err-invalid-issuer (u105)  - Issuer not authorized
err-revoked (u106)         - Credential revoked
err-invalid-data (u107)    - Invalid input data
```

### Data Maps
- `credentials` - Stores credential details
- `authorized-issuers` - Tracks approved issuers
- `holder-credentials` - Maps holders to their credentials
- `endorsements` - Stores credential endorsements
- `verification-log` - Records verification history

## Public Functions

### Issuer Management

#### `register-issuer`
```clarity
(register-issuer (name (string-utf8 100)))
```
Register as a credential issuer (requires approval).

**Parameters:**
- `name` - Organization name

**Returns:** `(ok true)` or error

---

#### `approve-issuer`
```clarity
(approve-issuer (issuer principal))
```
Approve a registered issuer (owner only).

**Parameters:**
- `issuer` - Principal address of issuer

**Returns:** `(ok true)` or error

---

#### `revoke-issuer`
```clarity
(revoke-issuer (issuer principal))
```
Revoke issuer authorization (owner only).

**Parameters:**
- `issuer` - Principal address of issuer

**Returns:** `(ok true)` or error

---

### Credential Operations

#### `issue-credential`
```clarity
(issue-credential 
  (holder principal)
  (credential-type (string-ascii 50))
  (title (string-utf8 100))
  (description (string-utf8 500))
  (expiry-date uint)
  (metadata-uri (string-ascii 256)))
```
Issue a new credential to a holder.

**Parameters:**
- `holder` - Recipient's principal address
- `credential-type` - Type (e.g., "certification", "license")
- `title` - Credential title
- `description` - Detailed description
- `expiry-date` - Block height when credential expires
- `metadata-uri` - IPFS/Arweave URI for additional data

**Returns:** `(ok credential-id)` or error

---

#### `revoke-credential`
```clarity
(revoke-credential (credential-id uint))
```
Revoke a credential (issuer or owner only).

**Parameters:**
- `credential-id` - ID of credential to revoke

**Returns:** `(ok true)` or error

---

#### `transfer-credential`
```clarity
(transfer-credential (credential-id uint) (new-holder principal))
```
Transfer credential ownership.

**Parameters:**
- `credential-id` - ID of credential to transfer
- `new-holder` - New holder's principal address

**Returns:** `(ok true)` or error

---

#### `verify-credential`
```clarity
(verify-credential (credential-id uint))
```
Verify credential validity (checks revocation and expiry).

**Parameters:**
- `credential-id` - ID to verify

**Returns:** `(ok true)` or error

---

#### `endorse-credential`
```clarity
(endorse-credential (credential-id uint) (endorsement-text (string-utf8 200)))
```
Add an endorsement to a credential.

**Parameters:**
- `credential-id` - ID to endorse
- `endorsement-text` - Endorsement message

**Returns:** `(ok true)` or error

---

## Read-Only Functions

### `get-credential`
```clarity
(get-credential (credential-id uint))
```
Retrieve complete credential details.

---

### `get-issuer-info`
```clarity
(get-issuer-info (issuer principal))
```
Get issuer information and statistics.

---

### `get-holder-credential-count`
```clarity
(get-holder-credential-count (holder principal))
```
Get total credentials held by an address.

---

### `is-credential-valid`
```clarity
(is-credential-valid (credential-id uint))
```
Check if credential is valid (not revoked, not expired).

---

### `get-endorsement-count`
```clarity
(get-endorsement-count (credential-id uint))
```
Get total endorsements for a credential.

---

### `get-total-credentials`
```clarity
(get-total-credentials)
```
Get total number of credentials issued.

---

## Usage Examples

### 1. Register and Approve an Issuer
```clarity
;; University registers
(contract-call? .credentials register-issuer u"Harvard University")

;; Owner approves
(contract-call? .credentials approve-issuer 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### 2. Issue a Credential
```clarity
(contract-call? .credentials issue-credential
  'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG
  "certification"
  u"Blockchain Developer Certificate"
  u"Completed advanced blockchain development course"
  u1000000  ;; expiry block height
  "ipfs://QmX..."
)
```

### 3. Verify a Credential
```clarity
(contract-call? .credentials verify-credential u1)
```

### 4. Endorse a Credential
```clarity
(contract-call? .credentials endorse-credential 
  u1 
  u"Excellent developer with strong blockchain skills")
```

## Security Features

✅ **Input Validation** - All user inputs validated before processing  
✅ **Authorization Checks** - Role-based access control on all operations  
✅ **Expiry Management** - Automatic expiry date validation  
✅ **Revocation System** - Credentials can be invalidated when necessary  
✅ **Audit Trail** - Complete verification and endorsement history  
✅ **No Warnings** - Passes Clarity static analyzer without warnings  

## Deployment

1. Deploy contract to Stacks blockchain (testnet or mainnet)
2. Note the contract address and deployment principal
3. The deployer becomes the contract owner with administrative privileges

## Testing Checklist

- [ ] Register multiple issuers
- [ ] Approve and revoke issuers
- [ ] Issue credentials with various parameters
- [ ] Transfer credentials between holders
- [ ] Verify valid and invalid credentials
- [ ] Add endorsements from multiple users
- [ ] Test revocation functionality
- [ ] Query read-only functions
- [ ] Test expiry date validation
- [ ] Verify authorization checks

