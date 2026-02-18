// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import "forge-std/Test.sol";
import "../contracts/EthCare.sol";

/**
 * @title EthCareTest
 * @notice Comprehensive Foundry test suite for EthCare contract
 * @dev Uses Foundry's testing framework with Solidity
 */
contract EthCareTest is Test {
    EthCare public ethCare;
    
    // Test accounts
    address public owner;
    address public account1;
    address public account2;
    address public viewer1;
    address public viewer2;
    
    // Test data
    bytes32 public profile1;
    bytes32 public profile2;
    string public timestamp1;
    string public ipfsHash1;
    string public ipfsHash2;
    string public password;
    
    // Events to test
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
    
    function setUp() public {
        // Deploy contract
        ethCare = new EthCare();
        
        // Set up test accounts
        owner = address(this);
        account1 = makeAddr("account1");
        account2 = makeAddr("account2");
        viewer1 = makeAddr("viewer1");
        viewer2 = makeAddr("viewer2");
        
        // Set up test data
        profile1 = keccak256("profile1");
        profile2 = keccak256("profile2");
        timestamp1 = "2024-02-13T12:00:00Z";
        ipfsHash1 = "QmTest1Hash";
        ipfsHash2 = "QmTest2Hash";
        password = "encryptedPassword123";
    }
    
    /*//////////////////////////////////////////////////////////////
                            DEPLOYMENT TESTS
    //////////////////////////////////////////////////////////////*/
    
    function test_Deployment_SetsCorrectOwner() public {
        assertEq(ethCare.contractOwner(), owner);
    }
    
    function test_Deployment_StartsWithZeroAccounts() public {
        assertEq(ethCare.getAccountCount(), 0);
    }
    
    function test_Deployment_StartsWithZeroUserFiles() public {
        assertEq(ethCare.getUserFilesCount(), 0);
    }
    
    /*//////////////////////////////////////////////////////////////
                        ACCOUNT MANAGEMENT TESTS
    //////////////////////////////////////////////////////////////*/
    
    function test_AddAccount_Success() public {
        vm.expectEmit(true, true, false, true);
        emit AccountAdded(account1, profile1, timestamp1);
        
        bool success = ethCare.addAccount(account1, profile1, timestamp1);
        assertTrue(success);
        
        (address owner_, bytes32 profile_, bool isEntity, bool active, string memory ts) = 
            ethCare.getAccount(account1);
        
        assertEq(owner_, account1);
        assertEq(profile_, profile1);
        assertTrue(isEntity);
        assertTrue(active);
        assertEq(ts, timestamp1);
    }
    
    function test_AddAccount_IncrementsCount() public {
        ethCare.addAccount(account1, profile1, timestamp1);
        assertEq(ethCare.getAccountCount(), 1);
        
        ethCare.addAccount(account2, profile2, timestamp1);
        assertEq(ethCare.getAccountCount(), 2);
    }
    
    function test_AddAccount_RevertsIfAccountExists() public {
        ethCare.addAccount(account1, profile1, timestamp1);
        
        vm.expectRevert(
            abi.encodeWithSelector(EthCare.AccountAlreadyExists.selector, account1)
        );
        ethCare.addAccount(account1, profile1, timestamp1);
    }
    
    function test_AddAccount_RevertsIfProfileEmpty() public {
        vm.expectRevert(EthCare.InvalidProfile.selector);
        ethCare.addAccount(account1, bytes32(0), timestamp1);
    }
    
    function test_AddAccount_AllowsMultipleAccountsWithDifferentProfiles() public {
        ethCare.addAccount(account1, profile1, timestamp1);
        ethCare.addAccount(account2, profile2, timestamp1);
        
        assertEq(ethCare.getAccountCount(), 2);
    }
    
    function test_GetAccountByProfile_RetrievesCorrectAccount() public {
        ethCare.addAccount(account1, profile1, timestamp1);
        
        (bytes32 p, address owner_, bool isEntity, bool active, string memory ts) = 
            ethCare.getAccountByProfile(profile1);
        
        assertEq(owner_, account1);
        assertEq(p, profile1);
        assertTrue(isEntity);
        assertTrue(active);
        assertEq(ts, timestamp1);
    }
    
    function test_GetAccountByProfile_ReturnsEmptyForNonExistent() public {
        (bytes32 p, address owner_, bool isEntity, , ) = 
            ethCare.getAccountByProfile(profile1);
        
        assertEq(owner_, address(0));
        assertEq(p, bytes32(0));
        assertFalse(isEntity);
    }
    
    function test_DeactivateAccount_Success() public {
        ethCare.addAccount(account1, profile1, timestamp1);
        
        string memory newTimestamp = "2024-02-14T12:00:00Z";
        
        vm.prank(account1);
        vm.expectEmit(true, false, false, true);
        emit AccountDeactivated(account1, newTimestamp);
        
        bool success = ethCare.deactivateAccount(account1, newTimestamp);
        assertTrue(success);
        
        (, , , bool active, string memory ts) = ethCare.getAccount(account1);
        assertFalse(active);
        assertEq(ts, newTimestamp);
    }
    
    function test_DeactivateAccount_RevertsIfAccountNotFound() public {
        vm.prank(account1);
        vm.expectRevert(
            abi.encodeWithSelector(EthCare.AccountNotFound.selector, account1)
        );
        ethCare.deactivateAccount(account1, timestamp1);
    }
    
    function test_DeactivateAccount_RevertsIfNotOwner() public {
        ethCare.addAccount(account1, profile1, timestamp1);
        
        vm.prank(account2);
        vm.expectRevert(
            abi.encodeWithSelector(EthCare.Unauthorized.selector, account2)
        );
        ethCare.deactivateAccount(account1, timestamp1);
    }
    
    /*//////////////////////////////////////////////////////////////
                        USER FILES TESTS
    //////////////////////////////////////////////////////////////*/
    
    function test_GetUserFiles_ReturnsZeroForNewUser() public {
        (address owner_, uint256 recordCount) = ethCare.getUserFiles(account1);
        assertEq(owner_, address(0));
        assertEq(recordCount, 0);
    }
    
    function test_GetUserFiles_ReturnsCorrectCountAfterAddingRecords() public {
        uint256 insertedTime = block.timestamp;
        
        vm.prank(account1);
        ethCare.addPersonalRecord(account1, ipfsHash1, password, insertedTime);
        
        (address owner_, uint256 recordCount) = ethCare.getUserFiles(account1);
        assertEq(owner_, account1);
        assertEq(recordCount, 1);
    }
    
    function test_GetUserFilesCount_IncrementsWhenNewUsersAddRecords() public {
        assertEq(ethCare.getUserFilesCount(), 0);
        
        uint256 insertedTime = block.timestamp;
        
        vm.prank(account1);
        ethCare.addPersonalRecord(account1, ipfsHash1, password, insertedTime);
        assertEq(ethCare.getUserFilesCount(), 1);
        
        vm.prank(account2);
        ethCare.addPersonalRecord(account2, ipfsHash2, password, insertedTime);
        assertEq(ethCare.getUserFilesCount(), 2);
    }
    
    /*//////////////////////////////////////////////////////////////
                        RECORDS MANAGEMENT TESTS
    //////////////////////////////////////////////////////////////*/
    
    function test_AddPersonalRecord_Success() public {
        uint256 insertedTime = block.timestamp;
        
        vm.prank(account1);
        vm.expectEmit(true, false, false, true);
        emit RecordAdded(account1, ipfsHash1, insertedTime);
        
        bool success = ethCare.addPersonalRecord(account1, ipfsHash1, password, insertedTime);
        assertTrue(success);
        
        uint256 recordCount = ethCare.getPersonalRecordsCount(account1);
        assertEq(recordCount, 1);
    }
    
    function test_AddPersonalRecord_RevertsIfNotOwner() public {
        uint256 insertedTime = block.timestamp;
        
        vm.prank(account2);
        vm.expectRevert(
            abi.encodeWithSelector(EthCare.Unauthorized.selector, account2)
        );
        ethCare.addPersonalRecord(account1, ipfsHash1, password, insertedTime);
    }
    
    function test_AddPersonalRecord_AllowsMultipleRecords() public {
        uint256 insertedTime = block.timestamp;
        
        vm.startPrank(account1);
        ethCare.addPersonalRecord(account1, ipfsHash1, password, insertedTime);
        ethCare.addPersonalRecord(account1, ipfsHash2, password, insertedTime + 1);
        vm.stopPrank();
        
        uint256 recordCount = ethCare.getPersonalRecordsCount(account1);
        assertEq(recordCount, 2);
    }
    
    function test_GetPersonalRecord_RetrievesCorrectRecord() public {
        uint256 insertedTime = block.timestamp;
        
        vm.prank(account1);
        ethCare.addPersonalRecord(account1, ipfsHash1, password, insertedTime);
        
        (bool found, string memory pwd, uint256 inserted) = 
            ethCare.getPersonalRecord(account1, ipfsHash1);
        
        assertTrue(found);
        assertEq(pwd, password);
        assertEq(inserted, insertedTime);
    }
    
    function test_GetPersonalRecord_ReturnsNotFoundForNonExistent() public {
        (bool found, string memory pwd, uint256 inserted) = 
            ethCare.getPersonalRecord(account1, ipfsHash1);
        
        assertFalse(found);
        assertEq(bytes(pwd).length, 0);
        assertEq(inserted, 0);
    }
    
    function test_GetPersonalRecord_ReturnsNotFoundForWrongOwner() public {
        uint256 insertedTime = block.timestamp;
        
        vm.prank(account1);
        ethCare.addPersonalRecord(account1, ipfsHash1, password, insertedTime);
        
        (bool found, , ) = ethCare.getPersonalRecord(account2, ipfsHash1);
        assertFalse(found);
    }
    
    function test_GetPersonalRecordAtIndex_RetrievesCorrectHash() public {
        uint256 insertedTime = block.timestamp;
        
        vm.startPrank(account1);
        ethCare.addPersonalRecord(account1, ipfsHash1, password, insertedTime);
        ethCare.addPersonalRecord(account1, ipfsHash2, password, insertedTime + 1);
        vm.stopPrank();
        
        string memory hash0 = ethCare.getPersonalRecordAtIndex(account1, 0);
        string memory hash1 = ethCare.getPersonalRecordAtIndex(account1, 1);
        
        assertEq(hash0, ipfsHash1);
        assertEq(hash1, ipfsHash2);
    }
    
    function test_GetPersonalRecordAtIndex_RevertsOnOutOfBounds() public {
        vm.expectRevert();
        ethCare.getPersonalRecordAtIndex(account1, 0);
    }
    
    /*//////////////////////////////////////////////////////////////
                        SHARING TESTS - TYPE 0 (ALL)
    //////////////////////////////////////////////////////////////*/
    
    function test_Share_Type0_SharesAllDocuments() public {
        uint256 timestamp = block.timestamp;
        
        vm.prank(account1);
        vm.expectEmit(true, true, false, true);
        emit DocumentShared(account1, viewer1, 0, "", timestamp);
        
        ethCare.share(account1, viewer1, 0, "", timestamp);
        
        assertTrue(ethCare.hasSharedWith(account1, viewer1));
    }
    
    function test_Share_Type0_AllowsAccessToAnyDocument() public {
        uint256 timestamp = block.timestamp;
        
        vm.startPrank(account1);
        ethCare.addPersonalRecord(account1, ipfsHash1, password, timestamp);
        ethCare.share(account1, viewer1, 0, "", timestamp);
        vm.stopPrank();
        
        assertTrue(ethCare.canAccess(account1, viewer1, ipfsHash1));
        assertTrue(ethCare.canAccess(account1, viewer1, ipfsHash2));
    }
    
    /*//////////////////////////////////////////////////////////////
                        SHARING TESTS - TYPE 1 (ONE)
    //////////////////////////////////////////////////////////////*/
    
    function test_Share_Type1_SharesSpecificDocument() public {
        uint256 timestamp = block.timestamp;
        
        vm.prank(account1);
        ethCare.share(account1, viewer1, 1, ipfsHash1, timestamp);
        
        assertTrue(ethCare.canAccess(account1, viewer1, ipfsHash1));
    }
    
    function test_Share_Type1_RevertsIfDocumentHashEmpty() public {
        uint256 timestamp = block.timestamp;
        
        vm.prank(account1);
        vm.expectRevert(EthCare.DocumentHashRequired.selector);
        ethCare.share(account1, viewer1, 1, "", timestamp);
    }
    
    function test_Share_Type1_DoesNotShareOtherDocuments() public {
        uint256 timestamp = block.timestamp;
        
        vm.prank(account1);
        ethCare.share(account1, viewer1, 1, ipfsHash1, timestamp);
        
        assertTrue(ethCare.canAccess(account1, viewer1, ipfsHash1));
        assertFalse(ethCare.canAccess(account1, viewer1, ipfsHash2));
    }
    
    /*//////////////////////////////////////////////////////////////
                        SHARING TESTS - TYPE 2 (NONE)
    //////////////////////////////////////////////////////////////*/
    
    function test_Share_Type2_RevokesAllAccess() public {
        uint256 timestamp = block.timestamp;
        
        vm.startPrank(account1);
        // First share all
        ethCare.share(account1, viewer1, 0, "", timestamp);
        assertTrue(ethCare.canAccess(account1, viewer1, ipfsHash1));
        
        // Then revoke
        ethCare.share(account1, viewer1, 2, "", timestamp + 1);
        assertFalse(ethCare.canAccess(account1, viewer1, ipfsHash1));
        vm.stopPrank();
    }
    
    /*//////////////////////////////////////////////////////////////
                        SHARING TESTS - TYPE 3 (DENY)
    //////////////////////////////////////////////////////////////*/
    
    function test_Share_Type3_DeniesSpecificDocument() public {
        uint256 timestamp = block.timestamp;
        
        vm.prank(account1);
        ethCare.share(account1, viewer1, 3, ipfsHash1, timestamp);
        
        assertFalse(ethCare.canAccess(account1, viewer1, ipfsHash1));
    }
    
    function test_Share_Type3_RevertsIfDocumentHashEmpty() public {
        uint256 timestamp = block.timestamp;
        
        vm.prank(account1);
        vm.expectRevert(EthCare.DocumentHashRequired.selector);
        ethCare.share(account1, viewer1, 3, "", timestamp);
    }
    
    /*//////////////////////////////////////////////////////////////
                        SHARING TESTS - ACCESS CONTROL
    //////////////////////////////////////////////////////////////*/
    
    function test_Share_RevertsIfNotOwner() public {
        uint256 timestamp = block.timestamp;
        
        vm.prank(account2);
        vm.expectRevert(
            abi.encodeWithSelector(EthCare.Unauthorized.selector, account2)
        );
        ethCare.share(account1, viewer1, 0, "", timestamp);
    }
    
    function test_Share_RevertsForInvalidShareType() public {
        uint256 timestamp = block.timestamp;
        uint256 invalidType = 4;
        
        vm.prank(account1);
        vm.expectRevert(
            abi.encodeWithSelector(EthCare.InvalidShareType.selector, invalidType)
        );
        ethCare.share(account1, viewer1, invalidType, "", timestamp);
    }
    
    /*//////////////////////////////////////////////////////////////
                        SHARING TESTS - TEMPORAL
    //////////////////////////////////////////////////////////////*/
    
    function test_Share_MostRecentTakesPrecedence() public {
        uint256 timestamp = block.timestamp;
        
        vm.startPrank(account1);
        
        // Share all
        ethCare.share(account1, viewer1, 0, "", timestamp);
        assertTrue(ethCare.canAccess(account1, viewer1, ipfsHash1));
        
        // Revoke all
        ethCare.share(account1, viewer1, 2, "", timestamp + 1);
        assertFalse(ethCare.canAccess(account1, viewer1, ipfsHash1));
        
        // Share specific document
        ethCare.share(account1, viewer1, 1, ipfsHash1, timestamp + 2);
        assertTrue(ethCare.canAccess(account1, viewer1, ipfsHash1));
        
        vm.stopPrank();
    }
    
    /*//////////////////////////////////////////////////////////////
                        SHARING TESTS - HAS SHARED
    //////////////////////////////////////////////////////////////*/
    
    function test_HasSharedWith_ReturnsFalseWhenNoSharing() public {
        assertFalse(ethCare.hasSharedWith(account1, viewer1));
    }
    
    function test_HasSharedWith_ReturnsTrueAfterSharing() public {
        uint256 timestamp = block.timestamp;
        
        vm.prank(account1);
        ethCare.share(account1, viewer1, 0, "", timestamp);
        
        assertTrue(ethCare.hasSharedWith(account1, viewer1));
    }
    
    /*//////////////////////////////////////////////////////////////
                        SHARING TESTS - CAN ACCESS
    //////////////////////////////////////////////////////////////*/
    
    function test_CanAccess_ReturnsFalseWhenNoSharing() public {
        assertFalse(ethCare.canAccess(account1, viewer1, ipfsHash1));
    }
    
    function test_CanAccess_ReturnsFalseForNonExistentOwner() public {
        assertFalse(ethCare.canAccess(address(0xdead), viewer1, ipfsHash1));
    }
    
    /*//////////////////////////////////////////////////////////////
                        INTEGRATION TESTS
    //////////////////////////////////////////////////////////////*/
    
    function test_Integration_CompletePatientDoctorWorkflow() public {
        uint256 timestamp = block.timestamp;
        
        // 1. Create patient account
        ethCare.addAccount(account1, profile1, timestamp1);
        
        // 2. Patient adds medical record
        vm.prank(account1);
        ethCare.addPersonalRecord(account1, ipfsHash1, password, timestamp);
        
        // 3. Patient shares record with doctor
        vm.prank(account1);
        ethCare.share(account1, viewer1, 1, ipfsHash1, timestamp);
        
        // 4. Verify doctor can access
        assertTrue(ethCare.canAccess(account1, viewer1, ipfsHash1));
        
        // 5. Verify record retrieval
        (bool found, string memory pwd, uint256 inserted) = 
            ethCare.getPersonalRecord(account1, ipfsHash1);
        assertTrue(found);
        assertEq(pwd, password);
        assertEq(inserted, timestamp);
    }
    
    function test_Integration_EmergencyAccessScenario() public {
        uint256 timestamp = block.timestamp;
        
        // Patient adds multiple records
        vm.startPrank(account1);
        ethCare.addPersonalRecord(account1, ipfsHash1, password, timestamp);
        ethCare.addPersonalRecord(account1, ipfsHash2, password, timestamp + 1);
        
        // Grant emergency access to all records
        ethCare.share(account1, viewer1, 0, "", timestamp);
        vm.stopPrank();
        
        // Verify access to all records
        assertTrue(ethCare.canAccess(account1, viewer1, ipfsHash1));
        assertTrue(ethCare.canAccess(account1, viewer1, ipfsHash2));
        
        // Revoke emergency access
        vm.prank(account1);
        ethCare.share(account1, viewer1, 2, "", timestamp + 2);
        
        // Verify no access
        assertFalse(ethCare.canAccess(account1, viewer1, ipfsHash1));
        assertFalse(ethCare.canAccess(account1, viewer1, ipfsHash2));
    }
    
    function test_Integration_MultiViewerPermissions() public {
        uint256 timestamp = block.timestamp;
        
        // Add records
        vm.startPrank(account1);
        ethCare.addPersonalRecord(account1, ipfsHash1, password, timestamp);
        ethCare.addPersonalRecord(account1, ipfsHash2, password, timestamp);
        
        // Share different documents with different viewers
        ethCare.share(account1, viewer1, 1, ipfsHash1, timestamp);
        ethCare.share(account1, viewer2, 1, ipfsHash2, timestamp);
        vm.stopPrank();
        
        // Viewer1 can only access ipfsHash1
        assertTrue(ethCare.canAccess(account1, viewer1, ipfsHash1));
        assertFalse(ethCare.canAccess(account1, viewer1, ipfsHash2));
        
        // Viewer2 can only access ipfsHash2
        assertFalse(ethCare.canAccess(account1, viewer2, ipfsHash1));
        assertTrue(ethCare.canAccess(account1, viewer2, ipfsHash2));
    }
    
    /*//////////////////////////////////////////////////////////////
                        FUZZ TESTS
    //////////////////////////////////////////////////////////////*/
    
    function testFuzz_AddAccount_WithRandomProfile(bytes32 randomProfile) public {
        vm.assume(randomProfile != bytes32(0));
        
        bool success = ethCare.addAccount(account1, randomProfile, timestamp1);
        assertTrue(success);
        
        (, bytes32 profile, , , ) = ethCare.getAccount(account1);
        assertEq(profile, randomProfile);
    }
    
    function testFuzz_Share_ValidShareTypes(uint256 shareType) public {
        vm.assume(shareType <= 3);
        
        uint256 timestamp = block.timestamp;
        string memory docHash = (shareType == 1 || shareType == 3) ? ipfsHash1 : "";
        
        vm.prank(account1);
        ethCare.share(account1, viewer1, shareType, docHash, timestamp);
        
        assertTrue(ethCare.hasSharedWith(account1, viewer1));
    }
    
    function testFuzz_Share_InvalidShareTypes(uint256 shareType) public {
        vm.assume(shareType > 3);
        
        uint256 timestamp = block.timestamp;
        
        vm.prank(account1);
        vm.expectRevert(
            abi.encodeWithSelector(EthCare.InvalidShareType.selector, shareType)
        );
        ethCare.share(account1, viewer1, shareType, "", timestamp);
    }
    
    function testFuzz_AddPersonalRecord_WithRandomData(
        string calldata randomHash,
        string calldata randomPassword,
        uint256 randomTimestamp
    ) public {
        vm.assume(bytes(randomHash).length > 0);
        vm.assume(randomTimestamp > 0);
        
        vm.prank(account1);
        bool success = ethCare.addPersonalRecord(
            account1,
            randomHash,
            randomPassword,
            randomTimestamp
        );
        assertTrue(success);
        
        (bool found, string memory pwd, uint256 ts) = 
            ethCare.getPersonalRecord(account1, randomHash);
        
        assertTrue(found);
        assertEq(pwd, randomPassword);
        assertEq(ts, randomTimestamp);
    }
}
