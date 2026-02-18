// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/**
 * @title EthCare
 * @author Modernized Healthcare Data Management Contract
 * @notice This contract manages healthcare records, account profiles, and document sharing permissions
 * @dev Uses modern Solidity patterns including custom errors, events, and proper access control
 */
contract EthCare {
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

    /*//////////////////////////////////////////////////////////////
                                 EVENTS
    //////////////////////////////////////////////////////////////*/

    event AccountAdded(address indexed account, bytes32 indexed profile, string timestamp);
    event AccountDeactivated(address indexed account, string timestamp);
    event RecordAdded(address indexed owner, string ipfsHash, uint256 timestamp);
    event DocumentShared(
        address indexed owner,
        address indexed viewer,
        uint256 shareType,
        string documentHash,
        uint256 timestamp
    );

    /*//////////////////////////////////////////////////////////////
                                 STRUCTS
    //////////////////////////////////////////////////////////////*/

    struct Account {
        address chainAddress;
        bytes32 profile;
        bool isEntity;
        string timestamp;
        bool active;
    }

    struct Record {
        address owner;
        string ipfsHash;
        string password;
        uint256 inserted;
        bool isEntity;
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
        DocumentShare[] documentShares;
        mapping(address => uint256) sharesListByAddress;
        bool isEntity;
    }

    struct DocumentShare {
        uint256 shareType;
        string documentHash;
        uint256 timestamp;
        bool isEntity;
    }

    /*//////////////////////////////////////////////////////////////
                            STATE VARIABLES
    //////////////////////////////////////////////////////////////*/

    address public immutable contractOwner;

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

    /*//////////////////////////////////////////////////////////////
                              CONSTRUCTOR
    //////////////////////////////////////////////////////////////*/

    constructor() {
        contractOwner = msg.sender;
    }

    /*//////////////////////////////////////////////////////////////
                          ACCOUNT MANAGEMENT
    //////////////////////////////////////////////////////////////*/

    /**
     * @notice Adds a new account to the system
     * @param ownerAddress The address of the account owner
     * @param profile The profile hash identifier
     * @param timestamp The timestamp of account creation
     * @return success True if the account was added successfully
     */
    function addAccount(
        address ownerAddress,
        bytes32 profile,
        string calldata timestamp
    ) external returns (bool success) {
        if (accountStructs[ownerAddress].isEntity) {
            revert AccountAlreadyExists(ownerAddress);
        }
        if (profile == bytes32(0)) revert InvalidProfile();

        accountStructs[ownerAddress] = Account({
            chainAddress: ownerAddress,
            profile: profile,
            isEntity: true,
            active: true,
            timestamp: timestamp
        });

        accountList.push(ownerAddress);
        accountAddressesByProfile[profile] = ownerAddress;

        emit AccountAdded(ownerAddress, profile, timestamp);
        return true;
    }

    /**
     * @notice Deactivates an existing account
     * @param ownerAddress The address of the account to deactivate
     * @param timestamp The timestamp of deactivation
     * @return success True if the account was deactivated successfully
     */
    function deactivateAccount(
        address ownerAddress,
        string calldata timestamp
    ) external onlyAccountOwner(ownerAddress) returns (bool success) {
        if (!accountStructs[ownerAddress].isEntity) {
            revert AccountNotFound(ownerAddress);
        }

        accountStructs[ownerAddress].active = false;
        accountStructs[ownerAddress].timestamp = timestamp;

        emit AccountDeactivated(ownerAddress, timestamp);
        return true;
    }

    /**
     * @notice Gets account information by profile hash
     * @param profile The profile hash to lookup
     * @return p The profile hash
     * @return owner The account owner address
     * @return isEntity Whether the account exists
     * @return active Whether the account is active
     * @return timestamp The last update timestamp
     */
    function getAccountByProfile(bytes32 profile)
        external
        view
        returns (
            bytes32 p,
            address owner,
            bool isEntity,
            bool active,
            string memory timestamp
        )
    {
        address ownerAddress = accountAddressesByProfile[profile];
        Account memory account = accountStructs[ownerAddress];
        return (
            account.profile,
            account.chainAddress,
            account.isEntity,
            account.active,
            account.timestamp
        );
    }

    /**
     * @notice Gets account information by address
     * @param ownerAddress The account address to lookup
     * @return owner The account owner address
     * @return profile The profile hash
     * @return isEntity Whether the account exists
     * @return active Whether the account is active
     * @return timestamp The last update timestamp
     */
    function getAccount(address ownerAddress)
        external
        view
        returns (
            address owner,
            bytes32 profile,
            bool isEntity,
            bool active,
            string memory timestamp
        )
    {
        Account memory account = accountStructs[ownerAddress];
        return (
            account.chainAddress,
            account.profile,
            account.isEntity,
            account.active,
            account.timestamp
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
     * @notice Adds a personal health record
     * @param owner The owner of the record
     * @param ipfsHash The IPFS hash of the record
     * @param password The encrypted password for the record
     * @param inserted The timestamp when the record was inserted
     * @return success True if the record was added successfully
     */
    function addPersonalRecord(
        address owner,
        string calldata ipfsHash,
        string calldata password,
        uint256 inserted
    ) external onlyAccountOwner(owner) returns (bool success) {
        if (!userFileStructs[owner].isEntity) {
            addUserFiles(owner);
        }

        documentLookupTable[ipfsHash] = Record({
            ipfsHash: ipfsHash,
            password: password,
            inserted: inserted,
            isEntity: true,
            owner: owner
        });

        userFileStructs[owner].personalRecordsList.push(ipfsHash);

        emit RecordAdded(owner, ipfsHash, inserted);
        return true;
    }

    /**
     * @notice Gets a personal health record
     * @param owner The owner of the record
     * @param ipfsHash The IPFS hash of the record
     * @return found Whether the record was found
     * @return password The encrypted password
     * @return inserted The timestamp when the record was inserted
     */
    function getPersonalRecord(address owner, string calldata ipfsHash)
        external
        view
        returns (bool found, string memory password, uint256 inserted)
    {
        Record memory record = documentLookupTable[ipfsHash];
        if (record.isEntity && record.owner == owner) {
            return (true, record.password, record.inserted);
        }
        return (false, "", 0);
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

    /*//////////////////////////////////////////////////////////////
                          SHARING MANAGEMENT
    //////////////////////////////////////////////////////////////*/

    /**
     * @notice Shares a document or grants access to a viewer
     * @dev ShareTypes: 0=All, 1=One (specific document), 2=None, 3=Deny
     * @param ownerAddress The owner of the document
     * @param viewer The address being granted access
     * @param shareType The type of sharing permission
     * @param documentHash The hash of the document (required for shareType 1 or 3)
     * @param timestamp The timestamp of the share action
     */
    function share(
        address ownerAddress,
        address viewer,
        uint256 shareType,
        string calldata documentHash,
        uint256 timestamp
    ) external onlyAccountOwner(ownerAddress) {
        // Create UserShares if it doesn't exist
        if (!allUserShares[ownerAddress].isEntity) {
            allUserShares[ownerAddress].owner = ownerAddress;
            allUserShares[ownerAddress].isEntity = true;
        }

        if (!allUserShares[ownerAddress].sharedWith[viewer].isEntity) {
            allUserShares[ownerAddress].sharedWith[viewer].owner = ownerAddress;
            allUserShares[ownerAddress].sharedWith[viewer].viewer = viewer;
            allUserShares[ownerAddress].sharedWith[viewer].isEntity = true;

            // Add empty entity in position 0
            DocumentShare memory zeroShare = DocumentShare({
                shareType: 0,
                documentHash: "",
                timestamp: 0,
                isEntity: false
            });
            allUserShares[ownerAddress].sharedWith[viewer].documentShares.push(zeroShare);
        }

        _validateShareType(shareType);
        if (shareType == 1 || shareType == 3) {
            if (bytes(documentHash).length == 0) revert DocumentHashRequired();
        }

        DocumentShare memory docShare = DocumentShare({
            shareType: shareType,
            documentHash: documentHash,
            timestamp: timestamp,
            isEntity: true
        });

        allUserShares[ownerAddress].sharedWith[viewer].documentShares.push(docShare);
        allUserShares[ownerAddress].sharedWith[viewer].sharesListByAddress[viewer] =
            allUserShares[ownerAddress].sharedWith[viewer].documentShares.length - 1;

        emit DocumentShared(ownerAddress, viewer, shareType, documentHash, timestamp);
    }

    /**
     * @notice Checks if an owner has shared anything with a viewer
     * @param owner The document owner
     * @param viewer The potential viewer
     * @return hasShared True if any sharing relationship exists
     */
    function hasSharedWith(address owner, address viewer) external view returns (bool hasShared) {
        if (!allUserShares[owner].isEntity) {
            return false;
        }

        if (!allUserShares[owner].sharedWith[viewer].isEntity) {
            return false;
        }

        return true;
    }

    /**
     * @notice Checks if a viewer can access a specific document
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
        if (!allUserShares[owner].isEntity) {
            return false;
        }

        if (!allUserShares[owner].sharedWith[viewer].isEntity) {
            return false;
        }

        if (allUserShares[owner].sharedWith[viewer].documentShares.length < 2) {
            return false;
        }

        // Work through the list from end to beginning
        for (
            uint256 i = allUserShares[owner].sharedWith[viewer].documentShares.length - 1;
            i > 0;
            --i
        ) {
            DocumentShare memory docShare = allUserShares[owner].sharedWith[viewer].documentShares[i];
            
            if (docShare.isEntity) {
                // Test for ALL (shareType 0)
                if (docShare.shareType == 0) {
                    return true;
                }
                // Test for NONE (shareType 2)
                if (docShare.shareType == 2) {
                    return false;
                }

                if (_compareStrings(documentHash, docShare.documentHash)) {
                    return docShare.shareType == 1;
                }
            }
        }

        return false;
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
    function _compareStrings(string memory a, string memory b) private pure returns (bool equal) {
        return keccak256(abi.encodePacked(a)) == keccak256(abi.encodePacked(b));
    }
}
