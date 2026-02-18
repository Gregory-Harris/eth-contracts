const { expect } = require("chai");
const { ethers } = require("hardhat");
const { loadFixture } = require("@nomicfoundation/hardhat-network-helpers");

describe("SampleContract", function () {
  // Fixture to deploy the contract
  async function deployContractFixture() {
    const [owner, addr1, addr2] = await ethers.getSigners();
    
    const SampleContract = await ethers.getContractFactory("SampleContract");
    const initialValue = 100;
    const contract = await SampleContract.deploy(initialValue);
    
    return { contract, owner, addr1, addr2, initialValue };
  }

  describe("Deployment", function () {
    it("Should set the right owner", async function () {
      const { contract, owner } = await loadFixture(deployContractFixture);
      expect(await contract.owner()).to.equal(owner.address);
    });

    it("Should set the initial value correctly", async function () {
      const { contract, initialValue } = await loadFixture(deployContractFixture);
      expect(await contract.getValue()).to.equal(initialValue);
    });
  });

  describe("setValue", function () {
    it("Should allow owner to set value", async function () {
      const { contract, owner } = await loadFixture(deployContractFixture);
      const newValue = 200;
      
      await expect(contract.setValue(newValue))
        .to.emit(contract, "ValueChanged")
        .withArgs(100, newValue, owner.address);
      
      expect(await contract.getValue()).to.equal(newValue);
    });

    it("Should revert when non-owner tries to set value", async function () {
      const { contract, addr1 } = await loadFixture(deployContractFixture);
      
      await expect(contract.connect(addr1).setValue(200))
        .to.be.revertedWithCustomError(contract, "Unauthorized")
        .withArgs(addr1.address);
    });

    it("Should revert when value is zero", async function () {
      const { contract } = await loadFixture(deployContractFixture);
      
      await expect(contract.setValue(0))
        .to.be.revertedWithCustomError(contract, "InvalidValue")
        .withArgs(0);
    });
  });

  describe("getValue", function () {
    it("Should return the current value", async function () {
      const { contract, initialValue } = await loadFixture(deployContractFixture);
      expect(await contract.getValue()).to.equal(initialValue);
    });

    it("Should return updated value after setValue", async function () {
      const { contract } = await loadFixture(deployContractFixture);
      const newValue = 300;
      
      await contract.setValue(newValue);
      expect(await contract.getValue()).to.equal(newValue);
    });
  });
});
