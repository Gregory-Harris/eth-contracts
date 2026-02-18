const hre = require("hardhat");

async function main() {
  console.log("Starting deployment...");

  // Deploy SampleContract
  const initialValue = 100;
  const SampleContract = await hre.ethers.getContractFactory("SampleContract");
  const contract = await SampleContract.deploy(initialValue);

  await contract.waitForDeployment();

  const contractAddress = await contract.getAddress();
  console.log(`SampleContract deployed to: ${contractAddress}`);
  console.log(`Initial value: ${initialValue}`);

  // Verify contract on Etherscan (if not on localhost/hardhat network)
  if (hre.network.name !== "hardhat" && hre.network.name !== "localhost") {
    console.log("Waiting for block confirmations...");
    await contract.deploymentTransaction().wait(6);
    
    console.log("Verifying contract on Etherscan...");
    try {
      await hre.run("verify:verify", {
        address: contractAddress,
        constructorArguments: [initialValue],
      });
      console.log("Contract verified successfully");
    } catch (error) {
      console.log("Error verifying contract:", error.message);
    }
  }
}

main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error(error);
    process.exit(1);
  });
