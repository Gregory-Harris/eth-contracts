# EthCare - Healthcare Records Management on Ethereum

A modernized Solidity smart contract for managing healthcare records, account profiles, and secure document sharing on the Ethereum blockchain.

## 🏥 Overview

EthCare is a healthcare data management system that allows:
- **Account Management**: Create and manage patient/provider accounts
- **Record Storage**: Store encrypted healthcare records on IPFS with on-chain references
- **Granular Sharing**: Share medical records with specific providers or grant emergency access
- **Access Control**: Fine-grained permission system with audit trail

## 📋 Features

### Modern Solidity Patterns (v0.8.24)
- ✅ Custom errors for gas-efficient error handling
- ✅ Events for all state changes (audit trail)
- ✅ Access control modifiers
- ✅ NatSpec documentation
- ✅ Immutable contract owner
- ✅ Memory optimization with calldata parameters

### Security Features
- 🔒 Owner-only access to sensitive functions
- 🔒 Account-based access control
- 🔒 Input validation
- 🔒 Protection against unauthorized data access

## 🏗️ Architecture

### Core Structs

**Account**
- Manages user profiles and account status
- Links blockchain addresses to profile identifiers

**Record**
- Stores IPFS hash of encrypted medical records
- Contains encrypted password for record access
- Tracks ownership and timestamps

**Sharing System**
- 4 sharing types: All (0), One (1), None (2), Deny (3)
- Temporal permissions (most recent takes precedence)
- Multi-viewer support

## 🚀 Quick Start

### Installation

```bash
# Clone or navigate to project directory
cd hardhat-project

# Install dependencies
npm install
```

### Compile Contracts

```bash
npm run compile
```

### Run Tests

```bash
# Run all tests
npm test

# Run only EthCare tests
npm run test:ethcare

# Run tests with gas reporting
npm run test:gas

# Run coverage report
npm run test:coverage
```

### Deploy

```bash
# Start local Hardhat node (in one terminal)
npm run node

# Deploy to local network (in another terminal)
npm run deploy:localhost

# Deploy to Sepolia testnet (configure .env first)
npm run deploy:sepolia
```

## 📊 Test Coverage

The test suite includes:

### Unit Tests
- ✅ Account creation and management
- ✅ Record addition and retrieval
- ✅ User files management
- ✅ All sharing scenarios (All, One, None, Deny)
- ✅ Access control validation
- ✅ Error handling and edge cases

### Functional Tests
- ✅ Complete patient-doctor workflow
- ✅ Emergency access scenarios
- ✅ Multi-viewer permissions
- ✅ Temporal permission changes

### Security Tests
- ✅ Unauthorized access prevention
- ✅ Owner-only function protection
- ✅ Input validation
- ✅ Boundary conditions

## 🔧 Contract Functions

### Account Management

```solidity
// Add a new account
addAccount(address ownerAddress, bytes32 profile, string timestamp)

// Deactivate an account
deactivateAccount(address ownerAddress, string timestamp)

// Get account by address
getAccount(address ownerAddress)

// Get account by profile hash
getAccountByProfile(bytes32 profile)

// Get total account count
getAccountCount()
```

### Records Management

```solidity
// Add a personal health record
addPersonalRecord(address owner, string ipfsHash, string password, uint256 inserted)

// Get a personal record
getPersonalRecord(address owner, string ipfsHash)

// Get record count for a user
getPersonalRecordsCount(address owner)

// Get record at specific index
getPersonalRecordAtIndex(address owner, uint256 index)
```

### Sharing Management

```solidity
// Share documents with a viewer
share(address owner, address viewer, uint256 shareType, string documentHash, uint256 timestamp)

// Check if owner has shared with viewer
hasSharedWith(address owner, address viewer)

// Check if viewer can access a specific document
canAccess(address owner, address viewer, string documentHash)
```

## 🔐 Share Types

| Type | Value | Description | Document Hash Required |
|------|-------|-------------|----------------------|
| All | 0 | Grant access to all documents | No |
| One | 1 | Grant access to one specific document | Yes |
| None | 2 | Revoke all access | No |
| Deny | 3 | Explicitly deny access to a document | Yes |

## 📝 Usage Examples

### Patient Adds Medical Record

```javascript
const ipfsHash = "QmYourIPFSHash";
const encryptedPassword = "encrypted_password_here";
const timestamp = Math.floor(Date.now() / 1000);

await ethCare.connect(patient).addPersonalRecord(
  patient.address,
  ipfsHash,
  encryptedPassword,
  timestamp
);
```

### Share Specific Record with Doctor

```javascript
const shareType = 1; // One specific document
const timestamp = Math.floor(Date.now() / 1000);

await ethCare.connect(patient).share(
  patient.address,
  doctor.address,
  shareType,
  ipfsHash,
  timestamp
);
```

### Grant Emergency Access

```javascript
const shareType = 0; // All documents
const timestamp = Math.floor(Date.now() / 1000);

await ethCare.connect(patient).share(
  patient.address,
  emergencyContact.address,
  shareType,
  "", // No specific document
  timestamp
);
```

### Check Access Permission

```javascript
const canAccess = await ethCare.canAccess(
  patient.address,
  doctor.address,
  ipfsHash
);
```

## 🎯 Improvements from Original

### Code Quality
- Modern Solidity 0.8.24 (from 0.8.28)
- Custom errors instead of require statements
- Proper use of `memory` and `calldata` keywords
- Fixed deprecated `constructor() public` syntax
- Fixed `keccak256` usage with `abi.encodePacked`

### Security
- Added access control modifiers
- Input validation
- Account existence checks
- Proper error messages

### Gas Optimization
- Custom errors save gas
- Immutable contract owner
- Efficient memory usage

### Developer Experience
- Comprehensive NatSpec documentation
- Clear event emissions
- Better function naming (camelCase)
- Extensive test coverage

### Testing
- 40+ test cases covering all scenarios
- Unit tests for each function
- Functional tests for complete workflows
- Security tests for access control
- Integration tests

## 📈 Gas Usage

Run gas reports with:
```bash
REPORT_GAS=true npm test
```

## 🛡️ Security Considerations

1. **IPFS Privacy**: Records stored on IPFS should be encrypted client-side
2. **Password Storage**: Passwords in contract are for encrypted records, not plain text
3. **Access Auditing**: All share actions emit events for audit trails
4. **Temporal Permissions**: Latest sharing action takes precedence
5. **Owner Control**: Only record owners can share their documents

## 🔄 Upgrade Path

This contract is not upgradeable by design for security. For upgrades:
1. Deploy new contract version
2. Migrate data (if needed)
3. Update frontend to use new contract address

## 📄 License

MIT

## 🤝 Contributing

Contributions welcome! Please:
1. Write tests for new features
2. Follow existing code style
3. Update documentation
4. Ensure all tests pass

## 📞 Support

For issues or questions:
- Review the test suite for usage examples
- Check function NatSpec documentation
- Review events emitted for debugging

## 🎓 Learning Resources

- [Solidity Documentation](https://docs.soliditylang.org)
- [Hardhat Documentation](https://hardhat.org)
- [IPFS Documentation](https://docs.ipfs.io)
- [Ethereum Development](https://ethereum.org/en/developers)
