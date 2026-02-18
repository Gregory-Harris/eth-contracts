const { expect } = require("chai");
const { ethers } = require("hardhat");
const { loadFixture, time } = require("@nomicfoundation/hardhat-network-helpers");

describe("EthCare", function () {
  // Fixture to deploy the contract
  async function deployEthCareFixture() {
    const [owner, account1, account2, viewer1, viewer2] = await ethers.getSigners();

    const EthCare = await ethers.getContractFactory("EthCare");
    const ethCare = await EthCare.deploy();

    // Helper values
    const profile1 = ethers.id("profile1");
    const profile2 = ethers.id("profile2");
    const timestamp = new Date().toISOString();
    const ipfsHash1 = "QmTest1Hash";
    const ipfsHash2 = "QmTest2Hash";
    const password = "encryptedPassword123";

    return {
      ethCare,
      owner,
      account1,
      account2,
      viewer1,
      viewer2,
      profile1,
      profile2,
      timestamp,
      ipfsHash1,
      ipfsHash2,
      password,
    };
  }

  describe("Deployment", function () {
    it("Should set the correct contract owner", async function () {
      const { ethCare, owner } = await loadFixture(deployEthCareFixture);
      expect(await ethCare.contractOwner()).to.equal(owner.address);
    });

    it("Should start with zero accounts", async function () {
      const { ethCare } = await loadFixture(deployEthCareFixture);
      expect(await ethCare.getAccountCount()).to.equal(0);
    });
  });

  describe("Account Management", function () {
    describe("addAccount", function () {
      it("Should add a new account successfully", async function () {
        const { ethCare, account1, profile1, timestamp } = await loadFixture(deployEthCareFixture);

        await expect(ethCare.addAccount(account1.address, profile1, timestamp))
          .to.emit(ethCare, "AccountAdded")
          .withArgs(account1.address, profile1, timestamp);

        const account = await ethCare.getAccount(account1.address);
        expect(account.owner).to.equal(account1.address);
        expect(account.profile).to.equal(profile1);
        expect(account.isEntity).to.be.true;
        expect(account.active).to.be.true;
        expect(account.timestamp).to.equal(timestamp);
      });

      it("Should increment account count", async function () {
        const { ethCare, account1, profile1, timestamp } = await loadFixture(deployEthCareFixture);

        await ethCare.addAccount(account1.address, profile1, timestamp);
        expect(await ethCare.getAccountCount()).to.equal(1);
      });

      it("Should revert if account already exists", async function () {
        const { ethCare, account1, profile1, timestamp } = await loadFixture(deployEthCareFixture);

        await ethCare.addAccount(account1.address, profile1, timestamp);

        await expect(ethCare.addAccount(account1.address, profile1, timestamp))
          .to.be.revertedWithCustomError(ethCare, "AccountAlreadyExists")
          .withArgs(account1.address);
      });

      it("Should revert if profile is empty", async function () {
        const { ethCare, account1, timestamp } = await loadFixture(deployEthCareFixture);

        await expect(ethCare.addAccount(account1.address, ethers.ZeroHash, timestamp))
          .to.be.revertedWithCustomError(ethCare, "InvalidProfile");
      });

      it("Should allow multiple accounts with different profiles", async function () {
        const { ethCare, account1, account2, profile1, profile2, timestamp } = await loadFixture(
          deployEthCareFixture
        );

        await ethCare.addAccount(account1.address, profile1, timestamp);
        await ethCare.addAccount(account2.address, profile2, timestamp);

        expect(await ethCare.getAccountCount()).to.equal(2);
      });
    });

    describe("getAccountByProfile", function () {
      it("Should retrieve account by profile hash", async function () {
        const { ethCare, account1, profile1, timestamp } = await loadFixture(deployEthCareFixture);

        await ethCare.addAccount(account1.address, profile1, timestamp);

        const account = await ethCare.getAccountByProfile(profile1);
        expect(account.owner).to.equal(account1.address);
        expect(account.p).to.equal(profile1);
        expect(account.isEntity).to.be.true;
        expect(account.active).to.be.true;
      });

      it("Should return empty data for non-existent profile", async function () {
        const { ethCare, profile1 } = await loadFixture(deployEthCareFixture);

        const account = await ethCare.getAccountByProfile(profile1);
        expect(account.isEntity).to.be.false;
      });
    });

    describe("deactivateAccount", function () {
      it("Should deactivate an account successfully", async function () {
        const { ethCare, account1, profile1, timestamp } = await loadFixture(deployEthCareFixture);

        await ethCare.addAccount(account1.address, profile1, timestamp);

        const newTimestamp = new Date().toISOString();
        await expect(ethCare.connect(account1).deactivateAccount(account1.address, newTimestamp))
          .to.emit(ethCare, "AccountDeactivated")
          .withArgs(account1.address, newTimestamp);

        const account = await ethCare.getAccount(account1.address);
        expect(account.active).to.be.false;
        expect(account.timestamp).to.equal(newTimestamp);
      });

      it("Should revert if account does not exist", async function () {
        const { ethCare, account1, timestamp } = await loadFixture(deployEthCareFixture);

        await expect(ethCare.connect(account1).deactivateAccount(account1.address, timestamp))
          .to.be.revertedWithCustomError(ethCare, "AccountNotFound")
          .withArgs(account1.address);
      });

      it("Should revert if caller is not the account owner", async function () {
        const { ethCare, account1, account2, profile1, timestamp } = await loadFixture(
          deployEthCareFixture
        );

        await ethCare.addAccount(account1.address, profile1, timestamp);

        await expect(ethCare.connect(account2).deactivateAccount(account1.address, timestamp))
          .to.be.revertedWithCustomError(ethCare, "Unauthorized")
          .withArgs(account2.address);
      });
    });
  });

  describe("User Files Management", function () {
    describe("getUserFiles", function () {
      it("Should return zero records for new user", async function () {
        const { ethCare, account1 } = await loadFixture(deployEthCareFixture);

        const userFiles = await ethCare.getUserFiles(account1.address);
        expect(userFiles.recordCount).to.equal(0);
      });

      it("Should return correct record count after adding files", async function () {
        const { ethCare, account1, ipfsHash1, password, timestamp } = await loadFixture(
          deployEthCareFixture
        );

        const insertedTime = Math.floor(Date.now() / 1000);
        await ethCare.connect(account1).addPersonalRecord(account1.address, ipfsHash1, password, insertedTime);

        const userFiles = await ethCare.getUserFiles(account1.address);
        expect(userFiles.recordCount).to.equal(1);
      });
    });

    describe("getUserFilesCount", function () {
      it("Should increment when new users add records", async function () {
        const { ethCare, account1, account2, ipfsHash1, ipfsHash2, password } = await loadFixture(
          deployEthCareFixture
        );

        const insertedTime = Math.floor(Date.now() / 1000);

        expect(await ethCare.getUserFilesCount()).to.equal(0);

        await ethCare.connect(account1).addPersonalRecord(account1.address, ipfsHash1, password, insertedTime);
        expect(await ethCare.getUserFilesCount()).to.equal(1);

        await ethCare.connect(account2).addPersonalRecord(account2.address, ipfsHash2, password, insertedTime);
        expect(await ethCare.getUserFilesCount()).to.equal(2);
      });
    });
  });

  describe("Records Management", function () {
    describe("addPersonalRecord", function () {
      it("Should add a personal record successfully", async function () {
        const { ethCare, account1, ipfsHash1, password } = await loadFixture(deployEthCareFixture);

        const insertedTime = Math.floor(Date.now() / 1000);

        await expect(
          ethCare.connect(account1).addPersonalRecord(account1.address, ipfsHash1, password, insertedTime)
        )
          .to.emit(ethCare, "RecordAdded")
          .withArgs(account1.address, ipfsHash1, insertedTime);

        const recordCount = await ethCare.getPersonalRecordsCount(account1.address);
        expect(recordCount).to.equal(1);
      });

      it("Should revert if caller is not the owner", async function () {
        const { ethCare, account1, account2, ipfsHash1, password } = await loadFixture(
          deployEthCareFixture
        );

        const insertedTime = Math.floor(Date.now() / 1000);

        await expect(
          ethCare.connect(account2).addPersonalRecord(account1.address, ipfsHash1, password, insertedTime)
        )
          .to.be.revertedWithCustomError(ethCare, "Unauthorized")
          .withArgs(account2.address);
      });

      it("Should allow multiple records for the same user", async function () {
        const { ethCare, account1, ipfsHash1, ipfsHash2, password } = await loadFixture(
          deployEthCareFixture
        );

        const insertedTime = Math.floor(Date.now() / 1000);

        await ethCare.connect(account1).addPersonalRecord(account1.address, ipfsHash1, password, insertedTime);
        await ethCare
          .connect(account1)
          .addPersonalRecord(account1.address, ipfsHash2, password, insertedTime + 1);

        const recordCount = await ethCare.getPersonalRecordsCount(account1.address);
        expect(recordCount).to.equal(2);
      });
    });

    describe("getPersonalRecord", function () {
      it("Should retrieve a personal record", async function () {
        const { ethCare, account1, ipfsHash1, password } = await loadFixture(deployEthCareFixture);

        const insertedTime = Math.floor(Date.now() / 1000);
        await ethCare.connect(account1).addPersonalRecord(account1.address, ipfsHash1, password, insertedTime);

        const record = await ethCare.getPersonalRecord(account1.address, ipfsHash1);
        expect(record.found).to.be.true;
        expect(record.password).to.equal(password);
        expect(record.inserted).to.equal(insertedTime);
      });

      it("Should return not found for non-existent record", async function () {
        const { ethCare, account1, ipfsHash1 } = await loadFixture(deployEthCareFixture);

        const record = await ethCare.getPersonalRecord(account1.address, ipfsHash1);
        expect(record.found).to.be.false;
        expect(record.password).to.equal("");
        expect(record.inserted).to.equal(0);
      });

      it("Should not return record if wrong owner", async function () {
        const { ethCare, account1, account2, ipfsHash1, password } = await loadFixture(
          deployEthCareFixture
        );

        const insertedTime = Math.floor(Date.now() / 1000);
        await ethCare.connect(account1).addPersonalRecord(account1.address, ipfsHash1, password, insertedTime);

        const record = await ethCare.getPersonalRecord(account2.address, ipfsHash1);
        expect(record.found).to.be.false;
      });
    });

    describe("getPersonalRecordAtIndex", function () {
      it("Should retrieve record hash at specific index", async function () {
        const { ethCare, account1, ipfsHash1, ipfsHash2, password } = await loadFixture(
          deployEthCareFixture
        );

        const insertedTime = Math.floor(Date.now() / 1000);
        await ethCare.connect(account1).addPersonalRecord(account1.address, ipfsHash1, password, insertedTime);
        await ethCare
          .connect(account1)
          .addPersonalRecord(account1.address, ipfsHash2, password, insertedTime + 1);

        const hash0 = await ethCare.getPersonalRecordAtIndex(account1.address, 0);
        const hash1 = await ethCare.getPersonalRecordAtIndex(account1.address, 1);

        expect(hash0).to.equal(ipfsHash1);
        expect(hash1).to.equal(ipfsHash2);
      });

      it("Should revert on out of bounds index", async function () {
        const { ethCare, account1 } = await loadFixture(deployEthCareFixture);

        await expect(ethCare.getPersonalRecordAtIndex(account1.address, 0)).to.be.reverted;
      });
    });
  });

  describe("Sharing Management", function () {
    describe("share - Share Type 0 (All)", function () {
      it("Should share all documents with a viewer", async function () {
        const { ethCare, account1, viewer1 } = await loadFixture(deployEthCareFixture);

        const timestamp = Math.floor(Date.now() / 1000);
        const shareType = 0; // All

        await expect(ethCare.connect(account1).share(account1.address, viewer1.address, shareType, "", timestamp))
          .to.emit(ethCare, "DocumentShared")
          .withArgs(account1.address, viewer1.address, shareType, "", timestamp);

        const hasShared = await ethCare.hasSharedWith(account1.address, viewer1.address);
        expect(hasShared).to.be.true;
      });
    });

    describe("share - Share Type 1 (One)", function () {
      it("Should share a specific document", async function () {
        const { ethCare, account1, viewer1, ipfsHash1 } = await loadFixture(deployEthCareFixture);

        const timestamp = Math.floor(Date.now() / 1000);
        const shareType = 1; // One document

        await expect(
          ethCare.connect(account1).share(account1.address, viewer1.address, shareType, ipfsHash1, timestamp)
        )
          .to.emit(ethCare, "DocumentShared")
          .withArgs(account1.address, viewer1.address, shareType, ipfsHash1, timestamp);
      });

      it("Should revert if document hash is empty for shareType 1", async function () {
        const { ethCare, account1, viewer1 } = await loadFixture(deployEthCareFixture);

        const timestamp = Math.floor(Date.now() / 1000);
        const shareType = 1;

        await expect(ethCare.connect(account1).share(account1.address, viewer1.address, shareType, "", timestamp))
          .to.be.revertedWithCustomError(ethCare, "DocumentHashRequired");
      });
    });

    describe("share - Share Type 2 (None)", function () {
      it("Should revoke all access", async function () {
        const { ethCare, account1, viewer1 } = await loadFixture(deployEthCareFixture);

        const timestamp = Math.floor(Date.now() / 1000);
        const shareType = 2; // None

        await expect(ethCare.connect(account1).share(account1.address, viewer1.address, shareType, "", timestamp))
          .to.emit(ethCare, "DocumentShared")
          .withArgs(account1.address, viewer1.address, shareType, "", timestamp);
      });
    });

    describe("share - Share Type 3 (Deny)", function () {
      it("Should deny access to a specific document", async function () {
        const { ethCare, account1, viewer1, ipfsHash1 } = await loadFixture(deployEthCareFixture);

        const timestamp = Math.floor(Date.now() / 1000);
        const shareType = 3; // Deny

        await expect(
          ethCare.connect(account1).share(account1.address, viewer1.address, shareType, ipfsHash1, timestamp)
        )
          .to.emit(ethCare, "DocumentShared")
          .withArgs(account1.address, viewer1.address, shareType, ipfsHash1, timestamp);
      });

      it("Should revert if document hash is empty for shareType 3", async function () {
        const { ethCare, account1, viewer1 } = await loadFixture(deployEthCareFixture);

        const timestamp = Math.floor(Date.now() / 1000);
        const shareType = 3;

        await expect(ethCare.connect(account1).share(account1.address, viewer1.address, shareType, "", timestamp))
          .to.be.revertedWithCustomError(ethCare, "DocumentHashRequired");
      });
    });

    describe("share - Access Control", function () {
      it("Should revert if caller is not the owner", async function () {
        const { ethCare, account1, account2, viewer1 } = await loadFixture(deployEthCareFixture);

        const timestamp = Math.floor(Date.now() / 1000);

        await expect(ethCare.connect(account2).share(account1.address, viewer1.address, 0, "", timestamp))
          .to.be.revertedWithCustomError(ethCare, "Unauthorized")
          .withArgs(account2.address);
      });
    });

    describe("share - Invalid ShareType", function () {
      it("Should revert for invalid share type", async function () {
        const { ethCare, account1, viewer1 } = await loadFixture(deployEthCareFixture);

        const timestamp = Math.floor(Date.now() / 1000);
        const invalidShareType = 4;

        await expect(
          ethCare.connect(account1).share(account1.address, viewer1.address, invalidShareType, "", timestamp)
        )
          .to.be.revertedWithCustomError(ethCare, "InvalidShareType")
          .withArgs(invalidShareType);
      });
    });

    describe("canAccess", function () {
      it("Should return true when shareType is 0 (All)", async function () {
        const { ethCare, account1, viewer1, ipfsHash1, password } = await loadFixture(
          deployEthCareFixture
        );

        const timestamp = Math.floor(Date.now() / 1000);

        // Add a record
        await ethCare.connect(account1).addPersonalRecord(account1.address, ipfsHash1, password, timestamp);

        // Share all documents
        await ethCare.connect(account1).share(account1.address, viewer1.address, 0, "", timestamp);

        const canAccess = await ethCare.canAccess(account1.address, viewer1.address, ipfsHash1);
        expect(canAccess).to.be.true;
      });

      it("Should return true for specific document when shareType is 1", async function () {
        const { ethCare, account1, viewer1, ipfsHash1, password } = await loadFixture(
          deployEthCareFixture
        );

        const timestamp = Math.floor(Date.now() / 1000);

        await ethCare.connect(account1).addPersonalRecord(account1.address, ipfsHash1, password, timestamp);
        await ethCare.connect(account1).share(account1.address, viewer1.address, 1, ipfsHash1, timestamp);

        const canAccess = await ethCare.canAccess(account1.address, viewer1.address, ipfsHash1);
        expect(canAccess).to.be.true;
      });

      it("Should return false for different document when shareType is 1", async function () {
        const { ethCare, account1, viewer1, ipfsHash1, ipfsHash2 } = await loadFixture(
          deployEthCareFixture
        );

        const timestamp = Math.floor(Date.now() / 1000);

        await ethCare.connect(account1).share(account1.address, viewer1.address, 1, ipfsHash1, timestamp);

        const canAccess = await ethCare.canAccess(account1.address, viewer1.address, ipfsHash2);
        expect(canAccess).to.be.false;
      });

      it("Should return false when shareType is 2 (None)", async function () {
        const { ethCare, account1, viewer1, ipfsHash1 } = await loadFixture(deployEthCareFixture);

        const timestamp = Math.floor(Date.now() / 1000);

        // First share all
        await ethCare.connect(account1).share(account1.address, viewer1.address, 0, "", timestamp);

        // Then revoke all access
        await ethCare.connect(account1).share(account1.address, viewer1.address, 2, "", timestamp + 1);

        const canAccess = await ethCare.canAccess(account1.address, viewer1.address, ipfsHash1);
        expect(canAccess).to.be.false;
      });

      it("Should return false when no sharing exists", async function () {
        const { ethCare, account1, viewer1, ipfsHash1 } = await loadFixture(deployEthCareFixture);

        const canAccess = await ethCare.canAccess(account1.address, viewer1.address, ipfsHash1);
        expect(canAccess).to.be.false;
      });

      it("Should use most recent share setting", async function () {
        const { ethCare, account1, viewer1, ipfsHash1 } = await loadFixture(deployEthCareFixture);

        const timestamp = Math.floor(Date.now() / 1000);

        // Share all
        await ethCare.connect(account1).share(account1.address, viewer1.address, 0, "", timestamp);
        expect(await ethCare.canAccess(account1.address, viewer1.address, ipfsHash1)).to.be.true;

        // Revoke all
        await ethCare.connect(account1).share(account1.address, viewer1.address, 2, "", timestamp + 1);
        expect(await ethCare.canAccess(account1.address, viewer1.address, ipfsHash1)).to.be.false;

        // Share specific document
        await ethCare.connect(account1).share(account1.address, viewer1.address, 1, ipfsHash1, timestamp + 2);
        expect(await ethCare.canAccess(account1.address, viewer1.address, ipfsHash1)).to.be.true;
      });
    });

    describe("hasSharedWith", function () {
      it("Should return false when no sharing exists", async function () {
        const { ethCare, account1, viewer1 } = await loadFixture(deployEthCareFixture);

        const hasShared = await ethCare.hasSharedWith(account1.address, viewer1.address);
        expect(hasShared).to.be.false;
      });

      it("Should return true after sharing", async function () {
        const { ethCare, account1, viewer1 } = await loadFixture(deployEthCareFixture);

        const timestamp = Math.floor(Date.now() / 1000);
        await ethCare.connect(account1).share(account1.address, viewer1.address, 0, "", timestamp);

        const hasShared = await ethCare.hasSharedWith(account1.address, viewer1.address);
        expect(hasShared).to.be.true;
      });
    });
  });

  describe("Integration Tests - Complete Workflows", function () {
    it("Should handle complete patient-doctor workflow", async function () {
      const { ethCare, account1, viewer1, profile1, ipfsHash1, password, timestamp } = await loadFixture(
        deployEthCareFixture
      );

      // 1. Create patient account
      await ethCare.addAccount(account1.address, profile1, timestamp);

      // 2. Patient adds medical record
      const insertedTime = Math.floor(Date.now() / 1000);
      await ethCare.connect(account1).addPersonalRecord(account1.address, ipfsHash1, password, insertedTime);

      // 3. Patient shares record with doctor
      await ethCare.connect(account1).share(account1.address, viewer1.address, 1, ipfsHash1, insertedTime);

      // 4. Verify doctor can access
      const canAccess = await ethCare.canAccess(account1.address, viewer1.address, ipfsHash1);
      expect(canAccess).to.be.true;

      // 5. Verify record retrieval
      const record = await ethCare.getPersonalRecord(account1.address, ipfsHash1);
      expect(record.found).to.be.true;
      expect(record.password).to.equal(password);
    });

    it("Should handle emergency access scenario", async function () {
      const { ethCare, account1, viewer1, ipfsHash1, ipfsHash2, password } = await loadFixture(
        deployEthCareFixture
      );

      const timestamp = Math.floor(Date.now() / 1000);

      // Patient adds multiple records
      await ethCare.connect(account1).addPersonalRecord(account1.address, ipfsHash1, password, timestamp);
      await ethCare.connect(account1).addPersonalRecord(account1.address, ipfsHash2, password, timestamp + 1);

      // Grant emergency access to all records
      await ethCare.connect(account1).share(account1.address, viewer1.address, 0, "", timestamp);

      // Verify access to all records
      expect(await ethCare.canAccess(account1.address, viewer1.address, ipfsHash1)).to.be.true;
      expect(await ethCare.canAccess(account1.address, viewer1.address, ipfsHash2)).to.be.true;

      // Revoke emergency access
      await ethCare.connect(account1).share(account1.address, viewer1.address, 2, "", timestamp + 2);

      // Verify no access
      expect(await ethCare.canAccess(account1.address, viewer1.address, ipfsHash1)).to.be.false;
      expect(await ethCare.canAccess(account1.address, viewer1.address, ipfsHash2)).to.be.false;
    });

    it("Should handle multi-viewer permissions correctly", async function () {
      const { ethCare, account1, viewer1, viewer2, ipfsHash1, ipfsHash2, password } = await loadFixture(
        deployEthCareFixture
      );

      const timestamp = Math.floor(Date.now() / 1000);

      // Add records
      await ethCare.connect(account1).addPersonalRecord(account1.address, ipfsHash1, password, timestamp);
      await ethCare.connect(account1).addPersonalRecord(account1.address, ipfsHash2, password, timestamp);

      // Share different documents with different viewers
      await ethCare.connect(account1).share(account1.address, viewer1.address, 1, ipfsHash1, timestamp);
      await ethCare.connect(account1).share(account1.address, viewer2.address, 1, ipfsHash2, timestamp);

      // Viewer1 can only access ipfsHash1
      expect(await ethCare.canAccess(account1.address, viewer1.address, ipfsHash1)).to.be.true;
      expect(await ethCare.canAccess(account1.address, viewer1.address, ipfsHash2)).to.be.false;

      // Viewer2 can only access ipfsHash2
      expect(await ethCare.canAccess(account1.address, viewer2.address, ipfsHash1)).to.be.false;
      expect(await ethCare.canAccess(account1.address, viewer2.address, ipfsHash2)).to.be.true;
    });
  });
});
