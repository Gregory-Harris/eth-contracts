const hre = require("hardhat");

async function main() {
  console.log("Starting EthCare contract deployment...");

  // Get the deployer account
  const [deployer] = await hre.ethers.getSigners();
  console.log("Deploying contracts with account:", deployer.address);

  // Get account balance
  const balance = await hre.ethers.provider.getBalance(deployer.address);
  console.log("Account balance:", hre.ethers.formatEther(balance), "ETH");

  // Deploy EthCare contract
  console.log("\nDeploying EthCare contract...");
  const EthCare = await hre.ethers.getContractFactory("EthCare");
  const ethCare = await EthCare.deploy();

  await ethCare.waitForDeployment();

  const contractAddress = await ethCare.getAddress();
  console.log("✅ EthCare deployed to:", contractAddress);
  console.log("Contract Owner:", await ethCare.contractOwner());

  // Verify contract on Etherscan (if not on localhost/hardhat network)
  if (hre.network.name !== "hardhat" && hre.network.name !== "localhost") {
    console.log("\nWaiting for block confirmations...");
    await ethCare.deploymentTransaction().wait(6);

    console.log("Verifying contract on Etherscan...");
    try {
      await hre.run("verify:verify", {
        address: contractAddress,
        constructorArguments: [],
      });
      console.log("✅ Contract verified successfully");
    } catch (error) {
      if (error.message.includes("Already Verified")) {
        console.log("Contract already verified!");
      } else {
        console.log("Error verifying contract:", error.message);
      }
    }
  }

  // Display deployment summary
  console.log("\n=== Deployment Summary ===");
  console.log("Network:", hre.network.name);
  console.log("Contract Address:", contractAddress);
  console.log("Deployer:", deployer.address);
  console.log("Contract Owner:", await ethCare.contractOwner());
  console.log("Initial Account Count:", await ethCare.getAccountCount());
  console.log("Initial User Files Count:", await ethCare.getUserFilesCount());
  console.log("========================\n");

  // Save deployment info to a file
  const fs = require("fs");
  const deploymentInfo = {
    network: hre.network.name,
    contractAddress: contractAddress,
    deployer: deployer.address,
    deploymentTime: new Date().toISOString(),
    blockNumber: await hre.ethers.provider.getBlockNumber(),
  };

  const deploymentsDir = "./deployments";
  if (!fs.existsSync(deploymentsDir)) {
    fs.mkdirSync(deploymentsDir);
  }

  fs.writeFileSync(
    `${deploymentsDir}/${hre.network.name}.json`,
    JSON.stringify(deploymentInfo, null, 2)
  );

  console.log(`Deployment info saved to ${deploymentsDir}/${hre.network.name}.json`);
}

main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error(error);
    process.exit(1);
  });
