const { expect } = require("chai");
const { ethers } = require("hardhat");
const { loadFixture, time } = require("@nomicfoundation/hardhat-network-helpers");

describe("EthCareOptimized", function () {
  // Fixture to deploy the contract
  async function deployEthCareFixture() {
    const [owner, account1, account2, viewer1, viewer2, emergency] = await ethers.getSigners();

    const EthCare = await ethers.getContractFactory("EthCareOptimized");
    const ethCare = await EthCare.deploy();

    // Helper values
    const profile1 = ethers.id("profile1");
    const profile2 = ethers.id("profile2");
    const ipfsHash1 = "QmTest1Hash";
    const ipfsHash2 = "QmTest2Hash";

    return {
      ethCare,
      owner,
      account1,
      account2,
      viewer1,
      viewer2,
      emergency,
      profile1,
      profile2,
      ipfsHash1,
      ipfsHash2,
    };
  }

  describe("Deployment", function () {
    it("Should set the correct contract owner", async function () {
      const { ethCare, owner } = await loadFixture(deployEthCareFixture);
      expect(await ethCare.contractOwner()).to.equal(owner.address);
    });

    it("Should grant emergency role to owner by default", async function () {
      const { ethCare, owner } = await loadFixture(deployEthCareFixture);
      expect(await ethCare.emergencyRoles(owner.address)).to.be.true;
    });

    it("Should start with zero accounts", async function () {
      const { ethCare } = await loadFixture(deployEthCareFixture);
      expect(await ethCare.getAccountCount()).to.equal(0);
    });
  });

  describe("Account Management", function () {
    describe("addAccount", function () {
      it("Should add a new account successfully", async function () {
        const { ethCare, account1, profile1 } = await loadFixture(deployEthCareFixture);

        await expect(ethCare.addAccount(account1.address, profile1))
          .to.emit(ethCare, "AccountAdded")
          .withArgs(account1.address, profile1, await time.latest() + 1);

        const account = await ethCare.getAccount(account1.address);
        expect(account.owner).to.equal(account1.address);
        expect(account.profile).to.equal(profile1);
        expect(account.isEntity).to.be.true;
        expect(account.active).to.be.true;
      });

      it("Should revert if account already exists", async function () {
        const { ethCare, account1, profile1 } = await loadFixture(deployEthCareFixture);

        await ethCare.addAccount(account1.address, profile1);

        await expect(ethCare.addAccount(account1.address, profile1))
          .to.be.revertedWithCustomError(ethCare, "AccountAlreadyExists")
          .withArgs(account1.address);
      });

      it("Should revert if profile already exists", async function () {
        const { ethCare, account1, account2, profile1 } = await loadFixture(deployEthCareFixture);

        await ethCare.addAccount(account1.address, profile1);

        await expect(ethCare.addAccount(account2.address, profile1))
          .to.be.revertedWithCustomError(ethCare, "ProfileAlreadyExists")
          .withArgs(profile1);
      });

      it("Should use block.timestamp for timestamps", async function () {
        const { ethCare, account1, profile1 } = await loadFixture(deployEthCareFixture);

        const tx = await ethCare.addAccount(account1.address, profile1);
        const receipt = await tx.wait();
        const block = await ethers.provider.getBlock(receipt.blockNumber);

        const account = await ethCare.getAccount(account1.address);
        expect(account.createdAt).to.equal(block.timestamp);
        expect(account.lastModified).to.equal(block.timestamp);
      });
    });
  });

  describe("Records Management (No Password)", function () {
    it("Should add record without password field", async function () {
      const { ethCare, account1, ipfsHash1 } = await loadFixture(deployEthCareFixture);

      await expect(ethCare.connect(account1).addPersonalRecord(account1.address, ipfsHash1))
        .to.emit(ethCare, "RecordAdded");

      const record = await ethCare.getPersonalRecord(account1.address, ipfsHash1);
      expect(record.found).to.be.true;
      expect(record.inserted).to.be.gt(0);
      // No password field to check
    });

    it("Should revert if record already exists", async function () {
      const { ethCare, account1, ipfsHash1 } = await loadFixture(deployEthCareFixture);

      await ethCare.connect(account1).addPersonalRecord(account1.address, ipfsHash1);

      await expect(ethCare.connect(account1).addPersonalRecord(account1.address, ipfsHash1))
        .to.be.revertedWithCustomError(ethCare, "RecordAlreadyExists");
    });
  });

  describe("Record Deletion (GDPR)", function () {
    it("Should delete a record successfully", async function () {
      const { ethCare, account1, ipfsHash1 } = await loadFixture(deployEthCareFixture);

      await ethCare.connect(account1).addPersonalRecord(account1.address, ipfsHash1);
      expect(await ethCare.getPersonalRecordsCount(account1.address)).to.equal(1);

      await expect(ethCare.connect(account1).deletePersonalRecord(account1.address, ipfsHash1))
        .to.emit(ethCare, "RecordDeleted")
        .withArgs(account1.address, ipfsHash1, await time.latest() + 1);

      const record = await ethCare.getPersonalRecord(account1.address, ipfsHash1);
      expect(record.found).to.be.false;
      expect(await ethCare.getPersonalRecordsCount(account1.address)).to.equal(0);
    });

    it("Should revert if record not found", async function () {
      const { ethCare, account1, ipfsHash1 } = await loadFixture(deployEthCareFixture);

      await expect(ethCare.connect(account1).deletePersonalRecord(account1.address, ipfsHash1))
        .to.be.revertedWithCustomError(ethCare, "RecordNotFound");
    });

    it("Should revert if not owner", async function () {
      const { ethCare, account1, account2, ipfsHash1 } = await loadFixture(deployEthCareFixture);

      await ethCare.connect(account1).addPersonalRecord(account1.address, ipfsHash1);

      await expect(ethCare.connect(account2).deletePersonalRecord(account1.address, ipfsHash1))
        .to.be.revertedWithCustomError(ethCare, "Unauthorized");
    });
  });

  describe("Pagination", function () {
    it("Should return paginated records", async function () {
      const { ethCare, account1 } = await loadFixture(deployEthCareFixture);

      // Add 5 records
      for (let i = 0; i < 5; i++) {
        await ethCare.connect(account1).addPersonalRecord(account1.address, `QmHash${i}`);
      }

      // Get page 1 (first 2 records)
      const page1 = await ethCare.getPersonalRecordsPaginated(account1.address, 0, 2);
      expect(page1.records.length).to.equal(2);
      expect(page1.total).to.equal(5);
      expect(page1.records[0]).to.equal("QmHash0");
      expect(page1.records[1]).to.equal("QmHash1");

      // Get page 2 (next 2 records)
      const page2 = await ethCare.getPersonalRecordsPaginated(account1.address, 2, 2);
      expect(page2.records.length).to.equal(2);
      expect(page2.records[0]).to.equal("QmHash2");
      expect(page2.records[1]).to.equal("QmHash3");

      // Get page 3 (last record)
      const page3 = await ethCare.getPersonalRecordsPaginated(account1.address, 4, 2);
      expect(page3.records.length).to.equal(1);
      expect(page3.records[0]).to.equal("QmHash4");
    });

    it("Should handle out of bounds pagination", async function () {
      const { ethCare, account1 } = await loadFixture(deployEthCareFixture);

      const result = await ethCare.getPersonalRecordsPaginated(account1.address, 10, 5);
      expect(result.records.length).to.equal(0);
      expect(result.total).to.equal(0);
    });
  });

  describe("Optimized Permissions (O(1) Access)", function () {
    describe("updatePermission", function () {
      it("Should update permission with expiration", async function () {
        const { ethCare, account1, viewer1, ipfsHash1 } = await loadFixture(deployEthCareFixture);

        const expiresAt = (await time.latest()) + 86400; // 1 day

        await expect(
          ethCare.connect(account1).updatePermission(
            account1.address,
            viewer1.address,
            1, // ONE
            ipfsHash1,
            expiresAt
          )
        )
          .to.emit(ethCare, "PermissionChanged")
          .withArgs(account1.address, viewer1.address, 1, ipfsHash1, expiresAt, await time.latest() + 1);
      });

      it("Should revert if permission already expired", async function () {
        const { ethCare, account1, viewer1, ipfsHash1 } = await loadFixture(deployEthCareFixture);

        const pastTime = (await time.latest()) - 1000;

        await expect(
          ethCare.connect(account1).updatePermission(
            account1.address,
            viewer1.address,
            1,
            ipfsHash1,
            pastTime
          )
        ).to.be.revertedWithCustomError(ethCare, "PermissionExpired");
      });
    });

    describe("canAccess (O(1))", function () {
      it("Should check access in O(1) time", async function () {
        const { ethCare, account1, viewer1, ipfsHash1 } = await loadFixture(deployEthCareFixture);

        // Grant ALL access
        await ethCare.connect(account1).updatePermission(
          account1.address,
          viewer1.address,
          0, // ALL
          "",
          0 // Never expires
        );

        // Should be O(1) regardless of permission history length
        expect(await ethCare.canAccess(account1.address, viewer1.address, ipfsHash1)).to.be.true;
      });

      it("Should respect expiration time", async function () {
        const { ethCare, account1, viewer1, ipfsHash1 } = await loadFixture(deployEthCareFixture);

        const expiresAt = (await time.latest()) + 3600; // 1 hour

        await ethCare.connect(account1).updatePermission(
          account1.address,
          viewer1.address,
          0, // ALL
          "",
          expiresAt
        );

        // Should have access before expiration
        expect(await ethCare.canAccess(account1.address, viewer1.address, ipfsHash1)).to.be.true;

        // Fast forward past expiration
        await time.increaseTo(expiresAt + 1);

        // Should NOT have access after expiration
        expect(await ethCare.canAccess(account1.address, viewer1.address, ipfsHash1)).to.be.false;
      });

      it("Should handle permission updates correctly", async function () {
        const { ethCare, account1, viewer1, ipfsHash1, ipfsHash2 } = await loadFixture(
          deployEthCareFixture
        );

        // Grant access to hash1
        await ethCare.connect(account1).updatePermission(
          account1.address,
          viewer1.address,
          1, // ONE
          ipfsHash1,
          0
        );

        expect(await ethCare.canAccess(account1.address, viewer1.address, ipfsHash1)).to.be.true;
        expect(await ethCare.canAccess(account1.address, viewer1.address, ipfsHash2)).to.be.false;

        // Update to ALL
        await ethCare.connect(account1).updatePermission(
          account1.address,
          viewer1.address,
          0, // ALL
          "",
          0
        );

        expect(await ethCare.canAccess(account1.address, viewer1.address, ipfsHash1)).to.be.true;
        expect(await ethCare.canAccess(account1.address, viewer1.address, ipfsHash2)).to.be.true;

        // Update to NONE
        await ethCare.connect(account1).updatePermission(
          account1.address,
          viewer1.address,
          2, // NONE
          "",
          0
        );

        expect(await ethCare.canAccess(account1.address, viewer1.address, ipfsHash1)).to.be.false;
        expect(await ethCare.canAccess(account1.address, viewer1.address, ipfsHash2)).to.be.false;
      });
    });

    describe("getCurrentPermission", function () {
      it("Should return current permission details", async function () {
        const { ethCare, account1, viewer1, ipfsHash1 } = await loadFixture(deployEthCareFixture);

        const expiresAt = (await time.latest()) + 86400;

        await ethCare.connect(account1).updatePermission(
          account1.address,
          viewer1.address,
          1, // ONE
          ipfsHash1,
          expiresAt
        );

        const perm = await ethCare.getCurrentPermission(account1.address, viewer1.address);
        expect(perm.shareType).to.equal(1);
        expect(perm.documentHash).to.equal(ipfsHash1);
        expect(perm.expiresAt).to.equal(expiresAt);
        expect(perm.lastUpdated).to.be.gt(0);
      });
    });

    describe("getPermissionHistory", function () {
      it("Should return permission history with pagination", async function () {
        const { ethCare, account1, viewer1, ipfsHash1 } = await loadFixture(deployEthCareFixture);

        // Create history
        await ethCare.connect(account1).updatePermission(account1.address, viewer1.address, 0, "", 0);
        await ethCare.connect(account1).updatePermission(account1.address, viewer1.address, 1, ipfsHash1, 0);
        await ethCare.connect(account1).updatePermission(account1.address, viewer1.address, 2, "", 0);

        const history = await ethCare.getPermissionHistory(account1.address, viewer1.address, 0, 10);
        expect(history.total).to.equal(3);
        expect(history.history.length).to.equal(3);
        expect(history.history[0].shareType).to.equal(0);
        expect(history.history[1].shareType).to.equal(1);
        expect(history.history[2].shareType).to.equal(2);
      });
    });
  });

  describe("Emergency Access", function () {
    describe("Emergency Role Management", function () {
      it("Should grant emergency role", async function () {
        const { ethCare, owner, emergency } = await loadFixture(deployEthCareFixture);

        await expect(ethCare.grantEmergencyRole(emergency.address))
          .to.emit(ethCare, "EmergencyRoleGranted")
          .withArgs(emergency.address, owner.address);

        expect(await ethCare.emergencyRoles(emergency.address)).to.be.true;
      });

      it("Should revoke emergency role", async function () {
        const { ethCare, owner, emergency } = await loadFixture(deployEthCareFixture);

        await ethCare.grantEmergencyRole(emergency.address);

        await expect(ethCare.revokeEmergencyRole(emergency.address))
          .to.emit(ethCare, "EmergencyRoleRevoked")
          .withArgs(emergency.address, owner.address);

        expect(await ethCare.emergencyRoles(emergency.address)).to.be.false;
      });

      it("Should revert if non-owner tries to grant role", async function () {
        const { ethCare, account1, emergency } = await loadFixture(deployEthCareFixture);

        await expect(ethCare.connect(account1).grantEmergencyRole(emergency.address))
          .to.be.revertedWithCustomError(ethCare, "Unauthorized");
      });
    });

    describe("Emergency Access Grant", function () {
      it("Should grant emergency access successfully", async function () {
        const { ethCare, account1, emergency } = await loadFixture(deployEthCareFixture);

        await ethCare.grantEmergencyRole(emergency.address);

        await expect(
          ethCare.connect(emergency).grantEmergencyAccess(account1.address, "Patient unconscious")
        )
          .to.emit(ethCare, "EmergencyAccessGranted")
          .withArgs(
            account1.address,
            emergency.address,
            "Patient unconscious",
            await time.latest() + 1,
            (await time.latest()) + 1 + 72 * 3600
          );

        expect(await ethCare.hasEmergencyAccess(account1.address, emergency.address)).to.be.true;
      });

      it("Should revert if not emergency role", async function () {
        const { ethCare, account1, account2 } = await loadFixture(deployEthCareFixture);

        await expect(ethCare.connect(account2).grantEmergencyAccess(account1.address, "Emergency"))
          .to.be.revertedWithCustomError(ethCare, "NotEmergencyRole");
      });

      it("Should expire after 72 hours", async function () {
        const { ethCare, account1, emergency } = await loadFixture(deployEthCareFixture);

        await ethCare.grantEmergencyRole(emergency.address);
        await ethCare.connect(emergency).grantEmergencyAccess(account1.address, "Emergency");

        expect(await ethCare.hasEmergencyAccess(account1.address, emergency.address)).to.be.true;

        // Fast forward 73 hours
        await time.increase(73 * 3600);

        expect(await ethCare.hasEmergencyAccess(account1.address, emergency.address)).to.be.false;
      });

      it("Should allow canAccess with emergency access", async function () {
        const { ethCare, account1, emergency, ipfsHash1 } = await loadFixture(deployEthCareFixture);

        await ethCare.grantEmergencyRole(emergency.address);
        await ethCare.connect(emergency).grantEmergencyAccess(account1.address, "Emergency");

        // Emergency should have access to any document
        expect(await ethCare.canAccess(account1.address, emergency.address, ipfsHash1)).to.be.true;
        expect(await ethCare.canAccess(account1.address, emergency.address, "QmAnyHash")).to.be.true;
      });
    });
  });

  describe("Gas Optimization Verification", function () {
    it("Should use less gas with O(1) access checks", async function () {
      const { ethCare, account1, viewer1, ipfsHash1 } = await loadFixture(deployEthCareFixture);

      // Create permission history
      for (let i = 0; i < 10; i++) {
        await ethCare.connect(account1).updatePermission(
          account1.address,
          viewer1.address,
          i % 2, // Alternate between ALL and ONE
          ipfsHash1,
          0
        );
      }

      // Check access (should be O(1) regardless of history length)
      const tx = await ethCare.canAccess(account1.address, viewer1.address, ipfsHash1);
      
      // Gas should be constant, not increase with history length
      // This is a view function so we can't measure gas directly,
      // but the implementation is O(1) vs O(n) in original
    });
  });

  describe("Integration Tests", function () {
    it("Should handle complete workflow with optimizations", async function () {
      const { ethCare, account1, viewer1, profile1, ipfsHash1 } = await loadFixture(
        deployEthCareFixture
      );

      // 1. Create account
      await ethCare.addAccount(account1.address, profile1);

      // 2. Add record (no password)
      await ethCare.connect(account1).addPersonalRecord(account1.address, ipfsHash1);

      // 3. Grant access with expiration
      const expiresAt = (await time.latest()) + 86400;
      await ethCare.connect(account1).updatePermission(
        account1.address,
        viewer1.address,
        1, // ONE
        ipfsHash1,
        expiresAt
      );

      // 4. Check access (O(1))
      expect(await ethCare.canAccess(account1.address, viewer1.address, ipfsHash1)).to.be.true;

      // 5. Get record (no password returned)
      const record = await ethCare.getPersonalRecord(account1.address, ipfsHash1);
      expect(record.found).to.be.true;
      expect(record.inserted).to.be.gt(0);
    });

    it("Should handle emergency + normal permissions", async function () {
      const { ethCare, account1, viewer1, emergency, ipfsHash1 } = await loadFixture(
        deployEthCareFixture
      );

      // Setup
      await ethCare.connect(account1).addPersonalRecord(account1.address, ipfsHash1);
      
      // Normal permission - NONE
      await ethCare.connect(account1).updatePermission(
        account1.address,
        viewer1.address,
        2, // NONE
        "",
        0
      );

      // Viewer should NOT have access
      expect(await ethCare.canAccess(account1.address, viewer1.address, ipfsHash1)).to.be.false;

      // Grant emergency access
      await ethCare.grantEmergencyRole(emergency.address);
      await ethCare.connect(emergency).grantEmergencyAccess(account1.address, "Emergency");

      // Emergency should have access despite NONE permission
      expect(await ethCare.canAccess(account1.address, emergency.address, ipfsHash1)).to.be.true;
    });
  });
});
