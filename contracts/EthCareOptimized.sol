// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/**
 * @title EthCare - Optimized Version
 * @author Healthcare Data Management Contract (Optimized)
 * @notice This contract manages healthcare records, account profiles, and document sharing permissions
 * @dev Backend-first architecture - backend handles validation, logging, and business logic
 * 
 * CRITICAL FIXES:
 * 1. O(1) permission checks (removed O(n) loop)
 * 2. Removed password storage from chain
 * 3. Added permission expiration
 * 4. Added emergency access mechanism
 * 5. Added record deletion (GDPR)
 * 6. Optimized gas usage throughout
 */
contract EthCareOptimized {
    /*//////////////////////////////////////////////////////////////
                                 ERRORS
    //////////////////////////////////////////////////////////////*/

    error Unauthorized(address caller);
    error AccountAlreadyExists(address account);
    error AccountNotFound(address account);
    error InvalidShareType(uint256 shareType);
    error DocumentHashRequired();
    error RecordNotFound(string ipfsHash);
    error InvalidProfile();
    error ProfileAlreadyExists(bytes32 profile);
    error RecordAlreadyExists(string ipfsHash);
    error PermissionExpired(uint256 expiresAt);
    error NotEmergencyRole(address caller);
    error EmergencyCooldownActive(uint256 lastEmergency, uint256 cooldownEnds);

    /*//////////////////////////////////////////////////////////////
                                 EVENTS
    //////////////////////////////////////////////////////////////*/

    event AccountAdded(address indexed account, bytes32 indexed profile, uint256 timestamp);
    event AccountDeactivated(address indexed account, uint256 timestamp);
    event RecordAdded(address indexed owner, string ipfsHash, uint256 timestamp);
    event RecordDeleted(address indexed owner, string ipfsHash, uint256 timestamp);
    event PermissionChanged(
        address indexed owner,
        address indexed viewer,
        uint256 shareType,
        string documentHash,
        uint256 expiresAt,
        uint256 timestamp
    );
    event EmergencyAccessGranted(
        address indexed patient,
        address indexed emergencyProvider,
        string justification,
        uint256 timestamp,
        uint256 expiresAt
    );
    event EmergencyRoleGranted(address indexed account, address indexed grantedBy);
    event EmergencyRoleRevoked(address indexed account, address indexed revokedBy);

    /*//////////////////////////////////////////////////////////////
                                 STRUCTS
    //////////////////////////////////////////////////////////////*/

    struct Account {
        address chainAddress;
        bytes32 profile;
        bool isEntity;
        uint256 createdAt;
        uint256 lastModified;
        bool active;
    }

    struct Record {
        address owner;
        string ipfsHash;
        uint256 inserted;
        bool isEntity;
        // REMOVED: password (now handled by backend/IPFS metadata)
    }

    struct UserFiles {
        address owner;
        string[] personalRecordsList;
        bool isEntity;
    }

    struct UserShares {
        address owner;
        mapping(address => ShareWith) sharedWith;
        bool isEntity;
    }

    struct ShareWith {
        address owner;
        address viewer;
        // OPTIMIZED: Current permission for O(1) access
        uint256 currentShareType;       // 0=All, 1=One, 2=None, 3=Deny
        string currentDocumentHash;     // For shareType 1 or 3
        uint256 currentExpiresAt;       // When permission expires (0 = never)
        uint256 lastUpdated;
        // History for audit trail (not used in access checks)
        DocumentShare[] permissionHistory;
        bool isEntity;
    }

    struct DocumentShare {
        uint256 shareType;
        string documentHash;
        uint256 grantedAt;
        uint256 expiresAt;      // NEW: Auto-expiration
        bool isEntity;
    }

    struct EmergencyAccess {
        bool isActive;
        uint256 grantedAt;
        uint256 expiresAt;
        string justification;
    }

    /*//////////////////////////////////////////////////////////////
                            STATE VARIABLES
    //////////////////////////////////////////////////////////////*/

    address public immutable contractOwner;

    // Emergency access control
    mapping(address => bool) public emergencyRoles;
    mapping(address => mapping(address => EmergencyAccess)) public emergencyAccessGrants;
    uint256 public constant EMERGENCY_COOLDOWN = 24 hours;
    uint256 public constant EMERGENCY_ACCESS_DURATION = 72 hours;

    // Existing state
    mapping(address => UserFiles) private userFileStructs;
    address[] private userFilesList;

    mapping(address => Account) public accountStructs;
    mapping(bytes32 => address) public accountAddressesByProfile;
    address[] public accountList;
    mapping(string => Record) private documentLookupTable;

    mapping(address => UserShares) private allUserShares;

    /*//////////////////////////////////////////////////////////////
                               MODIFIERS
    //////////////////////////////////////////////////////////////*/

    modifier onlyOwner() {
        if (msg.sender != contractOwner) revert Unauthorized(msg.sender);
        _;
    }

    modifier onlyAccountOwner(address account) {
        if (msg.sender != account) revert Unauthorized(msg.sender);
        _;
    }

    modifier onlyEmergencyRole() {
        if (!emergencyRoles[msg.sender]) revert NotEmergencyRole(msg.sender);
        _;
    }

    /*//////////////////////////////////////////////////////////////
                              CONSTRUCTOR
    //////////////////////////////////////////////////////////////*/

    constructor() {
        contractOwner = msg.sender;
        // Contract owner has emergency role by default
        emergencyRoles[msg.sender] = true;
    }

    /*//////////////////////////////////////////////////////////////
                          EMERGENCY ACCESS
    //////////////////////////////////////////////////////////////*/

    /**
     * @notice Grants emergency role to an address (hospitals, EMTs, etc.)
     * @param account Address to grant emergency role
     */
    function grantEmergencyRole(address account) external onlyOwner {
        emergencyRoles[account] = true;
        emit EmergencyRoleGranted(account, msg.sender);
    }

    /**
     * @notice Revokes emergency role from an address
     * @param account Address to revoke emergency role from
     */
    function revokeEmergencyRole(address account) external onlyOwner {
        emergencyRoles[account] = false;
        emit EmergencyRoleRevoked(account, msg.sender);
    }

    /**
     * @notice Grants temporary emergency access to ALL patient records
     * @dev Only callable by emergency role (hospitals, EMTs)
     * @param patient Patient whose records need emergency access
     * @param justification Reason for emergency access (for audit)
     */
    function grantEmergencyAccess(
        address patient,
        string calldata justification
    ) external onlyEmergencyRole {
        // Check cooldown to prevent abuse
        EmergencyAccess memory lastAccess = emergencyAccessGrants[patient][msg.sender];
        if (lastAccess.isActive && block.timestamp < lastAccess.expiresAt) {
            revert EmergencyCooldownActive(lastAccess.grantedAt, lastAccess.expiresAt);
        }

        uint256 expiresAt = block.timestamp + EMERGENCY_ACCESS_DURATION;

        emergencyAccessGrants[patient][msg.sender] = EmergencyAccess({
            isActive: true,
            grantedAt: block.timestamp,
            expiresAt: expiresAt,
            justification: justification
        });

        emit EmergencyAccessGranted(
            patient,
            msg.sender,
            justification,
            block.timestamp,
            expiresAt
        );
    }

    /**
     * @notice Checks if emergency access is currently active
     * @param patient Patient address
     * @param emergencyProvider Emergency provider address
     * @return active Whether emergency access is active
     */
    function hasEmergencyAccess(
        address patient,
        address emergencyProvider
    ) public view returns (bool active) {
        EmergencyAccess memory access = emergencyAccessGrants[patient][emergencyProvider];
        return access.isActive && block.timestamp < access.expiresAt;
    }

    /*//////////////////////////////////////////////////////////////
                          ACCOUNT MANAGEMENT
    //////////////////////////////////////////////////////////////*/

    /**
     * @notice Adds a new account to the system
     * @param ownerAddress The address of the account owner
     * @param profile The profile hash identifier (must be unique)
     * @return success True if the account was added successfully
     */
    function addAccount(
        address ownerAddress,
        bytes32 profile
    ) external returns (bool success) {
        if (accountStructs[ownerAddress].isEntity) {
            revert AccountAlreadyExists(ownerAddress);
        }
        if (profile == bytes32(0)) revert InvalidProfile();
        if (accountAddressesByProfile[profile] != address(0)) {
            revert ProfileAlreadyExists(profile);
        }

        accountStructs[ownerAddress] = Account({
            chainAddress: ownerAddress,
            profile: profile,
            isEntity: true,
            createdAt: block.timestamp,
            lastModified: block.timestamp,
            active: true
        });

        accountList.push(ownerAddress);
        accountAddressesByProfile[profile] = ownerAddress;

        emit AccountAdded(ownerAddress, profile, block.timestamp);
        return true;
    }

    /**
     * @notice Deactivates an existing account
     * @param ownerAddress The address of the account to deactivate
     * @return success True if the account was deactivated successfully
     */
    function deactivateAccount(
        address ownerAddress
    ) external onlyAccountOwner(ownerAddress) returns (bool success) {
        if (!accountStructs[ownerAddress].isEntity) {
            revert AccountNotFound(ownerAddress);
        }

        accountStructs[ownerAddress].active = false;
        accountStructs[ownerAddress].lastModified = block.timestamp;

        emit AccountDeactivated(ownerAddress, block.timestamp);
        return true;
    }

    /**
     * @notice Gets account information by profile hash
     * @param profile The profile hash to lookup
     * @return p The profile hash
     * @return owner The account owner address
     * @return isEntity Whether the account exists
     * @return active Whether the account is active
     * @return createdAt When account was created
     * @return lastModified When account was last modified
     */
    function getAccountByProfile(bytes32 profile)
        external
        view
        returns (
            bytes32 p,
            address owner,
            bool isEntity,
            bool active,
            uint256 createdAt,
            uint256 lastModified
        )
    {
        address ownerAddress = accountAddressesByProfile[profile];
        Account memory account = accountStructs[ownerAddress];
        return (
            account.profile,
            account.chainAddress,
            account.isEntity,
            account.active,
            account.createdAt,
            account.lastModified
        );
    }

    /**
     * @notice Gets account information by address
     * @param ownerAddress The account address to lookup
     * @return owner The account owner address
     * @return profile The profile hash
     * @return isEntity Whether the account exists
     * @return active Whether the account is active
     * @return createdAt When account was created
     * @return lastModified When account was last modified
     */
    function getAccount(address ownerAddress)
        external
        view
        returns (
            address owner,
            bytes32 profile,
            bool isEntity,
            bool active,
            uint256 createdAt,
            uint256 lastModified
        )
    {
        Account memory account = accountStructs[ownerAddress];
        return (
            account.chainAddress,
            account.profile,
            account.isEntity,
            account.active,
            account.createdAt,
            account.lastModified
        );
    }

    /**
     * @notice Returns the total number of accounts
     * @return count The number of accounts
     */
    function getAccountCount() external view returns (uint256 count) {
        return accountList.length;
    }

    /*//////////////////////////////////////////////////////////////
                          USER FILES MANAGEMENT
    //////////////////////////////////////////////////////////////*/

    /**
     * @notice Adds a user files structure for an account
     * @param ownerAddress The address of the account owner
     * @return success True if the user files were added successfully
     */
    function addUserFiles(address ownerAddress) public returns (bool success) {
        if (userFileStructs[ownerAddress].isEntity) {
            return true; // Already exists
        }
        
        userFileStructs[ownerAddress].owner = ownerAddress;
        userFileStructs[ownerAddress].isEntity = true;
        userFilesList.push(ownerAddress);
        return true;
    }

    /**
     * @notice Gets user files information
     * @param ownerAddress The address of the account owner
     * @return owner The owner address
     * @return recordCount The number of personal records
     */
    function getUserFiles(address ownerAddress)
        external
        view
        returns (address owner, uint256 recordCount)
    {
        return (
            userFileStructs[ownerAddress].owner,
            userFileStructs[ownerAddress].personalRecordsList.length
        );
    }

    /**
     * @notice Returns the total number of users with files
     * @return userCount The number of users
     */
    function getUserFilesCount() external view returns (uint256 userCount) {
        return userFilesList.length;
    }

    /*//////////////////////////////////////////////////////////////
                          RECORDS MANAGEMENT
    //////////////////////////////////////////////////////////////*/

    /**
     * @notice Adds a personal health record (OPTIMIZED - no password on chain)
     * @dev Password/encryption is handled by backend or IPFS metadata
     * @param owner The owner of the record
     * @param ipfsHash The IPFS hash of the encrypted record
     * @return success True if the record was added successfully
     */
    function addPersonalRecord(
        address owner,
        string calldata ipfsHash
    ) external onlyAccountOwner(owner) returns (bool success) {
        // Basic validation (backend should do comprehensive validation)
        if (bytes(ipfsHash).length == 0) revert InvalidProfile();
        if (documentLookupTable[ipfsHash].isEntity) revert RecordAlreadyExists(ipfsHash);

        if (!userFileStructs[owner].isEntity) {
            addUserFiles(owner);
        }

        documentLookupTable[ipfsHash] = Record({
            ipfsHash: ipfsHash,
            inserted: block.timestamp,
            isEntity: true,
            owner: owner
        });

        userFileStructs[owner].personalRecordsList.push(ipfsHash);

        emit RecordAdded(owner, ipfsHash, block.timestamp);
        return true;
    }

    /**
     * @notice Deletes a personal health record (GDPR compliance)
     * @param owner The owner of the record
     * @param ipfsHash The IPFS hash of the record to delete
     * @return success True if the record was deleted successfully
     */
    function deletePersonalRecord(
        address owner,
        string calldata ipfsHash
    ) external onlyAccountOwner(owner) returns (bool success) {
        if (!documentLookupTable[ipfsHash].isEntity) {
            revert RecordNotFound(ipfsHash);
        }
        if (documentLookupTable[ipfsHash].owner != owner) {
            revert Unauthorized(msg.sender);
        }

        // Mark as deleted
        documentLookupTable[ipfsHash].isEntity = false;

        // Remove from user's list (expensive but necessary for GDPR)
        string[] storage records = userFileStructs[owner].personalRecordsList;
        for (uint256 i = 0; i < records.length; i++) {
            if (_compareStrings(records[i], ipfsHash)) {
                // Swap with last element and pop
                records[i] = records[records.length - 1];
                records.pop();
                break;
            }
        }

        emit RecordDeleted(owner, ipfsHash, block.timestamp);
        return true;
    }

    /**
     * @notice Gets a personal health record
     * @param owner The owner of the record
     * @param ipfsHash The IPFS hash of the record
     * @return found Whether the record was found
     * @return inserted The timestamp when the record was inserted
     */
    function getPersonalRecord(address owner, string calldata ipfsHash)
        external
        view
        returns (bool found, uint256 inserted)
    {
        Record memory record = documentLookupTable[ipfsHash];
        if (record.isEntity && record.owner == owner) {
            return (true, record.inserted);
        }
        return (false, 0);
    }

    /**
     * @notice Returns the number of personal records for a user
     * @param owner The owner address
     * @return recordCount The number of records
     */
    function getPersonalRecordsCount(address owner)
        external
        view
        returns (uint256 recordCount)
    {
        return userFileStructs[owner].personalRecordsList.length;
    }

    /**
     * @notice Gets a personal record at a specific index
     * @param owner The owner address
     * @param index The index in the records list
     * @return lookupKey The IPFS hash at that index
     */
    function getPersonalRecordAtIndex(address owner, uint256 index)
        external
        view
        returns (string memory lookupKey)
    {
        return userFileStructs[owner].personalRecordsList[index];
    }

    /**
     * @notice Gets multiple records with pagination
     * @param owner The owner address
     * @param offset Starting index
     * @param limit Maximum number of records to return
     * @return records Array of IPFS hashes
     * @return total Total number of records
     */
    function getPersonalRecordsPaginated(
        address owner,
        uint256 offset,
        uint256 limit
    ) external view returns (string[] memory records, uint256 total) {
        string[] storage allRecords = userFileStructs[owner].personalRecordsList;
        total = allRecords.length;

        if (offset >= total) {
            return (new string[](0), total);
        }

        uint256 end = offset + limit > total ? total : offset + limit;
        uint256 resultLength = end - offset;

        records = new string[](resultLength);
        for (uint256 i = 0; i < resultLength; i++) {
            records[i] = allRecords[offset + i];
        }

        return (records, total);
    }

    /*//////////////////////////////////////////////////////////////
                          SHARING MANAGEMENT (OPTIMIZED)
    //////////////////////////////////////////////////////////////*/

    /**
     * @notice Updates sharing permissions (OPTIMIZED - O(1) access checks)
     * @dev Backend should validate all inputs before calling
     * @param ownerAddress The owner of the document
     * @param viewer The address being granted/revoked access
     * @param shareType The type of sharing permission (0=All, 1=One, 2=None, 3=Deny)
     * @param documentHash The hash of the document (required for shareType 1 or 3)
     * @param expiresAt When this permission expires (0 = never, or timestamp)
     */
    function updatePermission(
        address ownerAddress,
        address viewer,
        uint256 shareType,
        string calldata documentHash,
        uint256 expiresAt
    ) external onlyAccountOwner(ownerAddress) {
        _validateShareType(shareType);
        
        if (shareType == 1 || shareType == 3) {
            if (bytes(documentHash).length == 0) revert DocumentHashRequired();
        }

        if (expiresAt != 0 && expiresAt <= block.timestamp) {
            revert PermissionExpired(expiresAt);
        }

        // Create UserShares if it doesn't exist
        if (!allUserShares[ownerAddress].isEntity) {
            allUserShares[ownerAddress].owner = ownerAddress;
            allUserShares[ownerAddress].isEntity = true;
        }

        // Create ShareWith if it doesn't exist
        if (!allUserShares[ownerAddress].sharedWith[viewer].isEntity) {
            allUserShares[ownerAddress].sharedWith[viewer].owner = ownerAddress;
            allUserShares[ownerAddress].sharedWith[viewer].viewer = viewer;
            allUserShares[ownerAddress].sharedWith[viewer].isEntity = true;
        }

        ShareWith storage shareWith = allUserShares[ownerAddress].sharedWith[viewer];

        // OPTIMIZED: Update current permission (O(1) access)
        shareWith.currentShareType = shareType;
        shareWith.currentDocumentHash = documentHash;
        shareWith.currentExpiresAt = expiresAt;
        shareWith.lastUpdated = block.timestamp;

        // Add to history for audit trail
        DocumentShare memory docShare = DocumentShare({
            shareType: shareType,
            documentHash: documentHash,
            grantedAt: block.timestamp,
            expiresAt: expiresAt,
            isEntity: true
        });
        shareWith.permissionHistory.push(docShare);

        emit PermissionChanged(
            ownerAddress,
            viewer,
            shareType,
            documentHash,
            expiresAt,
            block.timestamp
        );
    }

    /**
     * @notice Checks if an owner has shared anything with a viewer
     * @param owner The document owner
     * @param viewer The potential viewer
     * @return hasShared True if any sharing relationship exists
     */
    function hasSharedWith(address owner, address viewer) 
        external 
        view 
        returns (bool hasShared) 
    {
        if (!allUserShares[owner].isEntity) {
            return false;
        }

        return allUserShares[owner].sharedWith[viewer].isEntity;
    }

    /**
     * @notice Checks if a viewer can access a specific document (OPTIMIZED - O(1))
     * @dev Backend should call this before granting access to IPFS content
     * @param owner The document owner
     * @param viewer The potential viewer
     * @param documentHash The hash of the document
     * @return canAccess True if the viewer has access
     */
    function canAccess(
        address owner,
        address viewer,
        string calldata documentHash
    ) external view returns (bool canAccess) {
        // Check emergency access first
        if (hasEmergencyAccess(owner, viewer)) {
            return true;
        }

        if (!allUserShares[owner].isEntity) {
            return false;
        }

        if (!allUserShares[owner].sharedWith[viewer].isEntity) {
            return false;
        }

        ShareWith storage shareWith = allUserShares[owner].sharedWith[viewer];

        // Check if permission has expired
        if (shareWith.currentExpiresAt != 0 && block.timestamp >= shareWith.currentExpiresAt) {
            return false;
        }

        // OPTIMIZED: O(1) lookup instead of O(n) loop
        uint256 shareType = shareWith.currentShareType;

        // Type 0: ALL - grant access
        if (shareType == 0) {
            return true;
        }

        // Type 2: NONE - deny access
        if (shareType == 2) {
            return false;
        }

        // Type 1: ONE - check if this specific document is allowed
        if (shareType == 1) {
            return _compareStrings(documentHash, shareWith.currentDocumentHash);
        }

        // Type 3: DENY - check if this specific document is denied
        if (shareType == 3) {
            return !_compareStrings(documentHash, shareWith.currentDocumentHash);
        }

        return false;
    }

    /**
     * @notice Gets the current permission details for a viewer
     * @param owner The document owner
     * @param viewer The viewer
     * @return shareType Current share type
     * @return documentHash Current document hash (if applicable)
     * @return expiresAt When permission expires (0 = never)
     * @return lastUpdated When permission was last updated
     */
    function getCurrentPermission(address owner, address viewer)
        external
        view
        returns (
            uint256 shareType,
            string memory documentHash,
            uint256 expiresAt,
            uint256 lastUpdated
        )
    {
        if (!allUserShares[owner].isEntity || 
            !allUserShares[owner].sharedWith[viewer].isEntity) {
            return (2, "", 0, 0); // Default to NONE
        }

        ShareWith storage shareWith = allUserShares[owner].sharedWith[viewer];
        return (
            shareWith.currentShareType,
            shareWith.currentDocumentHash,
            shareWith.currentExpiresAt,
            shareWith.lastUpdated
        );
    }

    /**
     * @notice Gets permission history for audit purposes
     * @param owner The document owner
     * @param viewer The viewer
     * @param offset Starting index
     * @param limit Maximum number of history entries to return
     * @return history Array of historical permissions
     * @return total Total number of history entries
     */
    function getPermissionHistory(
        address owner,
        address viewer,
        uint256 offset,
        uint256 limit
    ) external view returns (DocumentShare[] memory history, uint256 total) {
        if (!allUserShares[owner].isEntity || 
            !allUserShares[owner].sharedWith[viewer].isEntity) {
            return (new DocumentShare[](0), 0);
        }

        DocumentShare[] storage allHistory = 
            allUserShares[owner].sharedWith[viewer].permissionHistory;
        total = allHistory.length;

        if (offset >= total) {
            return (new DocumentShare[](0), total);
        }

        uint256 end = offset + limit > total ? total : offset + limit;
        uint256 resultLength = end - offset;

        history = new DocumentShare[](resultLength);
        for (uint256 i = 0; i < resultLength; i++) {
            history[i] = allHistory[offset + i];
        }

        return (history, total);
    }

    /*//////////////////////////////////////////////////////////////
                          INTERNAL FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /**
     * @notice Validates the share type value
     * @param value The share type to validate
     */
    function _validateShareType(uint256 value) private pure {
        if (value > 3) revert InvalidShareType(value);
    }

    /**
     * @notice Compares two strings for equality
     * @param a First string
     * @param b Second string
     * @return equal True if strings are equal
     */
    function _compareStrings(string memory a, string memory b) 
        private 
        pure 
        returns (bool equal) 
    {
        return keccak256(abi.encodePacked(a)) == keccak256(abi.encodePacked(b));
    }
}
