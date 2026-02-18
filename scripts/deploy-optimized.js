const hre = require("hardhat");

async function main() {
  console.log("================================================");
  console.log("   Deploying EthCareOptimized Contract");
  console.log("================================================\n");

  // Get the deployer account
  const [deployer] = await hre.ethers.getSigners();
  console.log("Deploying with account:", deployer.address);

  // Get account balance
  const balance = await hre.ethers.provider.getBalance(deployer.address);
  console.log("Account balance:", hre.ethers.formatEther(balance), "ETH\n");

  // Deploy EthCareOptimized contract
  console.log("Deploying EthCareOptimized contract...");
  const EthCareOptimized = await hre.ethers.getContractFactory("EthCareOptimized");
  const ethCare = await EthCareOptimized.deploy();

  await ethCare.waitForDeployment();

  const contractAddress = await ethCare.getAddress();
  console.log("✅ EthCareOptimized deployed to:", contractAddress);
  console.log("Contract Owner:", await ethCare.contractOwner());
  console.log("Emergency Role (Owner):", await ethCare.emergencyRoles(deployer.address));

  // Display key improvements
  console.log("\n=== Key Optimizations ===");
  console.log("✅ O(1) permission checks (removed O(n) loop)");
  console.log("✅ Password removed from chain (privacy)");
  console.log("✅ Permission expiration (auto-cleanup)");
  console.log("✅ Emergency access system");
  console.log("✅ Record deletion (GDPR)");
  console.log("✅ uint256 timestamps (gas savings)");
  console.log("✅ Pagination support");
  console.log("✅ Profile collision prevention");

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

  // Save deployment info to a file
  const fs = require("fs");
  const deploymentInfo = {
    network: hre.network.name,
    contractName: "EthCareOptimized",
    contractAddress: contractAddress,
    deployer: deployer.address,
    deploymentTime: new Date().toISOString(),
    blockNumber: await hre.ethers.provider.getBlockNumber(),
    optimizations: [
      "O(1) permission checks",
      "Password removed from chain",
      "Permission expiration",
      "Emergency access system",
      "Record deletion (GDPR)",
      "uint256 timestamps",
      "Pagination support",
      "Profile collision prevention"
    ]
  };

  const deploymentsDir = "./deployments";
  if (!fs.existsSync(deploymentsDir)) {
    fs.mkdirSync(deploymentsDir);
  }

  fs.writeFileSync(
    `${deploymentsDir}/${hre.network.name}-optimized.json`,
    JSON.stringify(deploymentInfo, null, 2)
  );

  console.log(`\nDeployment info saved to ${deploymentsDir}/${hre.network.name}-optimized.json`);

  // Configuration recommendations
  console.log("\n=== Next Steps ===");
  console.log("1. Grant emergency roles to hospitals/EMTs:");
  console.log(`   await ethCare.grantEmergencyRole(hospitalAddress)`);
  console.log("\n2. Update backend configuration:");
  console.log(`   CONTRACT_ADDRESS = "${contractAddress}"`);
  console.log("\n3. Test emergency access flow");
  console.log("\n4. Monitor gas usage and optimization impact");
  console.log("\n5. Review OPTIMIZATIONS.md for integration guide");
  console.log("\n================================================\n");
}

main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error(error);
    process.exit(1);
  });
