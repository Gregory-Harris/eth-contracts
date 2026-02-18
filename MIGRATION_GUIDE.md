# Migration Guide: EthCare → EthCareOptimized

## Overview

This guide helps you migrate from the original `EthCare.sol` to the optimized `EthCareOptimized.sol` contract.

---

## 🔄 Breaking Changes

### 1. **Function Signature Changes**

#### `addAccount`
```solidity
// BEFORE
function AddAccount(address ownerAddress, bytes32 profile, string timestamp)

// AFTER (camelCase + no timestamp parameter)
function addAccount(address ownerAddress, bytes32 profile)
```

**Migration:**
```javascript
// Old
await ethCare.AddAccount(address, profile, "2024-02-13T10:00:00Z");

// New (timestamp set automatically)
await ethCare.addAccount(address, profile);
```

---

#### `deactivateAccount`
```solidity
// BEFORE
function DeactivateAccount(address ownerAddress, string timestamp)

// AFTER (no timestamp parameter)
function deactivateAccount(address ownerAddress)
```

**Migration:**
```javascript
// Old
await ethCare.DeactivateAccount(address, "2024-02-13T10:00:00Z");

// New
await ethCare.deactivateAccount(address);
```

---

#### `addPersonalRecord`
```solidity
// BEFORE
function addPersonalRecord(address owner, string ipfsHash, string password, uint256 inserted)

// AFTER (NO PASSWORD, NO TIMESTAMP)
function addPersonalRecord(address owner, string ipfsHash)
```

**Migration:**
```javascript
// Old
await ethCare.addPersonalRecord(
    owner,
    "QmHash123",
    "encrypted_password",
    timestamp
);

// New (password handled by backend/IPFS)
await ethCare.addPersonalRecord(
    owner,
    "QmHash123"
);

// Backend handles encryption
await ipfs.add(encryptedFile, {
    metadata: {
        encryptedKey: encryptForPatient(key)
    }
});
```

---

#### `share` → `updatePermission`
```solidity
// BEFORE
function share(address ownerAddress, address viewer, uint256 shareType, string documentHash, uint256 timestamp)

// AFTER (renamed + expiration added)
function updatePermission(address ownerAddress, address viewer, uint256 shareType, string documentHash, uint256 expiresAt)
```

**Migration:**
```javascript
// Old
await ethCare.share(owner, viewer, 1, "QmHash", timestamp);

// New (with expiration)
const expiresAt = Math.floor(Date.now() / 1000) + 86400; // 24 hours
await ethCare.updatePermission(owner, viewer, 1, "QmHash", expiresAt);

// New (never expires)
await ethCare.updatePermission(owner, viewer, 1, "QmHash", 0);
```

---

### 2. **Return Value Changes**

#### `getAccount`
```solidity
// BEFORE
returns (address owner, bytes32 profile, bool isEntity, bool active, string timestamp)

// AFTER
returns (address owner, bytes32 profile, bool isEntity, bool active, uint256 createdAt, uint256 lastModified)
```

**Migration:**
```javascript
// Old
const [owner, profile, isEntity, active, timestamp] = await ethCare.getAccount(address);
console.log(timestamp); // "2024-02-13T10:00:00Z"

// New
const [owner, profile, isEntity, active, createdAt, lastModified] = await ethCare.getAccount(address);
console.log(new Date(createdAt * 1000).toISOString()); // Convert to ISO string
```

---

#### `getPersonalRecord`
```solidity
// BEFORE
returns (bool found, string password, uint256 inserted)

// AFTER (NO PASSWORD)
returns (bool found, uint256 inserted)
```

**Migration:**
```javascript
// Old
const [found, password, inserted] = await ethCare.getPersonalRecord(owner, ipfsHash);
if (found) {
    decryptedKey = decrypt(password);
    file = await ipfs.cat(ipfsHash);
    decryptedFile = decrypt(file, decryptedKey);
}

// New (password from IPFS/backend)
const [found, inserted] = await ethCare.getPersonalRecord(owner, ipfsHash);
if (found) {
    // Get encryption metadata from IPFS or backend
    const metadata = await ipfs.files.stat(ipfsHash);
    const encryptedKey = metadata.metadata.encryptedKey;
    decryptedKey = decryptWithPrivateKey(encryptedKey);
    file = await ipfs.cat(ipfsHash);
    decryptedFile = decrypt(file, decryptedKey);
}
```

---

### 3. **Function Name Changes**

All functions now use camelCase:

| Old | New |
|-----|-----|
| `AddAccount` | `addAccount` |
| `DeactivateAccount` | `deactivateAccount` |
| `TestAccountByProfile` | Removed |
| `GetAccount` | `getAccount` |
| `GetAccountByProfile` | `getAccountByProfile` |
| `GetAccountCount` | `getAccountCount` |
| `AddUserFiles` | `addUserFiles` |
| `Share` | `updatePermission` |
| `HasSharedWith` | `hasSharedWith` |
| `CanAccess` | `canAccess` |

---

## 🆕 New Features

### 1. **Emergency Access**

```javascript
// Grant emergency role
await ethCare.grantEmergencyRole(hospitalAddress);

// Grant emergency access
await ethCare.connect(hospital).grantEmergencyAccess(
    patientAddress,
    "Patient unconscious, needs immediate care"
);

// Check emergency access
const hasAccess = await ethCare.hasEmergencyAccess(patientAddress, hospitalAddress);

// Emergency access auto-expires after 72 hours
```

---

### 2. **Record Deletion (GDPR)**

```javascript
// Delete a record
await ethCare.connect(patient).deletePersonalRecord(
    patientAddress,
    "QmHash123"
);

// Record is marked as deleted and removed from lists
const [found, inserted] = await ethCare.getPersonalRecord(patientAddress, "QmHash123");
console.log(found); // false
```

---

### 3. **Pagination**

```javascript
// Get first 10 records
const page1 = await ethCare.getPersonalRecordsPaginated(patientAddress, 0, 10);
console.log(page1.records); // Array of 10 IPFS hashes
console.log(page1.total);   // Total number of records

// Get next 10 records
const page2 = await ethCare.getPersonalRecordsPaginated(patientAddress, 10, 10);
```

---

### 4. **Permission History**

```javascript
// Get current permission
const current = await ethCare.getCurrentPermission(ownerAddress, viewerAddress);
console.log({
    shareType: current.shareType,
    documentHash: current.documentHash,
    expiresAt: current.expiresAt,
    lastUpdated: current.lastUpdated
});

// Get permission history (for audit)
const history = await ethCare.getPermissionHistory(ownerAddress, viewerAddress, 0, 100);
console.log(history.total);    // Total history entries
console.log(history.history);  // Array of historical permissions
```

---

## 📋 Migration Checklist

### Backend Changes:

- [ ] Update contract ABI
- [ ] Update contract address
- [ ] Remove password handling from blockchain calls
- [ ] Add encryption/decryption logic to backend
- [ ] Update timestamp handling (string → uint256)
- [ ] Add expiration time to permission calls
- [ ] Update function names to camelCase
- [ ] Add emergency access endpoints
- [ ] Add record deletion endpoints
- [ ] Implement pagination
- [ ] Update return value parsing

### Frontend Changes:

- [ ] Update contract imports
- [ ] Change function call signatures
- [ ] Remove password from UI (backend handles it)
- [ ] Add expiration UI for permissions
- [ ] Add emergency access UI (for hospitals)
- [ ] Add record deletion UI
- [ ] Implement pagination controls
- [ ] Update timestamp display (convert from Unix)
- [ ] Test all workflows end-to-end

---

## 🔧 Code Examples

### Complete Migration Example

```javascript
// ==========================================
// OLD CODE (Original EthCare)
// ==========================================

class OriginalEthCareAPI {
    async addRecord(patientId, ipfsHash, encryptedPassword) {
        const timestamp = Math.floor(Date.now() / 1000);
        const tx = await this.ethCare.addPersonalRecord(
            patientId,
            ipfsHash,
            encryptedPassword,  // ❌ On-chain
            timestamp           // ❌ Manual timestamp
        );
        return tx.wait();
    }
    
    async shareRecord(ownerId, viewerId, ipfsHash) {
        const timestamp = Math.floor(Date.now() / 1000);
        const tx = await this.ethCare.Share(  // ❌ Capital S
            ownerId,
            viewerId,
            1,
            ipfsHash,
            timestamp  // ❌ Manual timestamp
        );
        return tx.wait();
    }
    
    async getRecord(ownerId, ipfsHash) {
        const [found, password, inserted] = await this.ethCare.getPersonalRecord(
            ownerId,
            ipfsHash
        );
        
        if (!found) return null;
        
        return {
            ipfsHash,
            password,  // ❌ From blockchain
            inserted
        };
    }
}

// ==========================================
// NEW CODE (EthCareOptimized)
// ==========================================

class OptimizedEthCareAPI {
    async addRecord(patientId, fileBuffer) {
        // 1. Encrypt file
        const encryptedBuffer = await this.encryptForPatient(fileBuffer, patientId);
        
        // 2. Upload to IPFS with encrypted key in metadata
        const result = await this.ipfs.add(encryptedBuffer, {
            metadata: {
                encryptedKey: await this.getEncryptedKey(patientId)
            }
        });
        
        // 3. Store reference on blockchain (NO PASSWORD)
        const tx = await this.ethCare.addPersonalRecord(
            patientId,
            result.path  // ✅ Only IPFS hash
            // ✅ Timestamp automatic
        );
        
        return tx.wait();
    }
    
    async shareRecord(ownerId, viewerId, ipfsHash, hours = 24) {
        // Calculate expiration
        const expiresAt = hours > 0 
            ? Math.floor(Date.now() / 1000) + (hours * 3600)
            : 0; // 0 = never expires
        
        const tx = await this.ethCare.updatePermission(  // ✅ Renamed
            ownerId,
            viewerId,
            1,
            ipfsHash,
            expiresAt  // ✅ Expiration
        );
        
        return tx.wait();
    }
    
    async getRecord(ownerId, ipfsHash, requesterId) {
        // 1. Check permission on-chain
        const canAccess = await this.ethCare.canAccess(ownerId, requesterId, ipfsHash);
        if (!canAccess) throw new Error('Access denied');
        
        // 2. Get record metadata
        const [found, inserted] = await this.ethCare.getPersonalRecord(
            ownerId,
            ipfsHash
        );
        
        if (!found) return null;
        
        // 3. Get file from IPFS
        const file = await this.ipfs.cat(ipfsHash);
        
        // 4. Get encryption key from IPFS metadata or backend
        const metadata = await this.ipfs.files.stat(ipfsHash);
        const encryptedKey = metadata.metadata?.encryptedKey;
        
        // 5. Decrypt
        const decryptedKey = await this.decryptKey(encryptedKey, requesterId);
        const decryptedFile = await this.decrypt(file, decryptedKey);
        
        return {
            ipfsHash,
            file: decryptedFile,
            inserted,
            // ✅ No password from blockchain
        };
    }
    
    // NEW: Emergency access
    async grantEmergencyAccess(patientId, providerId, justification) {
        // Verify provider has emergency role
        const hasRole = await this.ethCare.emergencyRoles(providerId);
        if (!hasRole) throw new Error('Not authorized for emergency access');
        
        // Log in backend
        await this.db.emergencyAccess.insert({
            patientId,
            providerId,
            justification,
            timestamp: Date.now(),
            ipAddress: this.request.ip
        });
        
        // Grant on-chain
        const tx = await this.ethCare.connect(provider).grantEmergencyAccess(
            patientId,
            justification
        );
        
        // Send alerts
        await this.notifications.alertPatient(patientId, 'Emergency access granted');
        
        return tx.wait();
    }
    
    // NEW: Delete record
    async deleteRecord(patientId, ipfsHash) {
        // 1. Delete from blockchain
        const tx = await this.ethCare.connect(patient).deletePersonalRecord(
            patientId,
            ipfsHash
        );
        await tx.wait();
        
        // 2. Unpin from IPFS
        await this.ipfs.pin.rm(ipfsHash);
        
        // 3. Log deletion (keep audit trail)
        await this.db.auditLog.insert({
            action: 'RECORD_DELETED',
            patientId,
            ipfsHash,
            timestamp: Date.now()
        });
    }
    
    // NEW: Paginated records
    async getRecords(patientId, page = 1, pageSize = 10) {
        const offset = (page - 1) * pageSize;
        const result = await this.ethCare.getPersonalRecordsPaginated(
            patientId,
            offset,
            pageSize
        );
        
        return {
            records: result.records,
            total: result.total,
            page,
            pageSize,
            totalPages: Math.ceil(result.total / pageSize)
        };
    }
}
```

---

## 🧪 Testing Migration

```javascript
describe("Migration Tests", () => {
    it("Should work with new contract", async () => {
        // Deploy new contract
        const optimized = await EthCareOptimized.deploy();
        
        // Test new functionality
        await optimized.addAccount(patient, profile);
        await optimized.connect(patient).addPersonalRecord(patient, ipfsHash);
        
        // Test with expiration
        const expires = (await time.latest()) + 86400;
        await optimized.connect(patient).updatePermission(
            patient,
            doctor,
            1,
            ipfsHash,
            expires
        );
        
        expect(await optimized.canAccess(patient, doctor, ipfsHash)).to.be.true;
    });
});
```

---

## 📞 Support

If you encounter issues during migration:

1. Check function signatures in contract ABI
2. Review OPTIMIZATIONS.md for detailed changes
3. Run test suite: `npm run test:optimized`
4. Compare with examples in this guide

---

## ✅ Post-Migration Verification

After migration, verify:

- [ ] All accounts migrated
- [ ] All records accessible
- [ ] Permissions working correctly
- [ ] Emergency access tested
- [ ] Record deletion working
- [ ] Pagination functioning
- [ ] Gas costs reduced
- [ ] All tests passing
- [ ] Backend integration complete
- [ ] Frontend updated and tested
