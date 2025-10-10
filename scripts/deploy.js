const hre = require("hardhat");

async function main() {
  console.log("Deploying NFTLPHook to Arbitrum...");

  // Get the deployer account
  const [deployer] = await ethers.getSigners();
  console.log("Deploying contracts with account:", deployer.address);

  // Deploy the NFTLPHook contract
  const NFTLPHook = await ethers.getContractFactory("NFTLPHook");
  const nftLPHook = await NFTLPHook.deploy();
  
  await nftLPHook.waitForDeployment();
  const address = await nftLPHook.getAddress();

  console.log("NFTLPHook deployed to:", address);
  console.log("\nContract Configuration:");
  console.log("- Network: Arbitrum");
  console.log("- ETH/USDC Pool (0.05%):", await nftLPHook.POOL_500());
  console.log("- ETH/USDC Pool (0.30%):", await nftLPHook.POOL_3000());
  console.log("- Position Manager:", await nftLPHook.POSITION_MANAGER());
  
  const guardrails = await nftLPHook.getGuardrails();
  console.log("\nGuardrails:");
  console.log("- Max Gas Price:", ethers.formatUnits(guardrails._maxGasPrice, "gwei"), "gwei");
  console.log("- Max Slippage:", guardrails._maxSlippageBps / 100, "%");
  console.log("- Max Drawdown:", guardrails._maxDrawdownBps / 100, "%");

  // Wait for block confirmations before verifying
  console.log("\nWaiting for block confirmations...");
  await nftLPHook.deploymentTransaction().wait(5);

  // Verify contract on Arbiscan if API key is available
  if (process.env.ARBISCAN_API_KEY) {
    console.log("\nVerifying contract on Arbiscan...");
    try {
      await hre.run("verify:verify", {
        address: address,
        constructorArguments: [],
      });
      console.log("Contract verified successfully!");
    } catch (error) {
      console.log("Error verifying contract:", error.message);
    }
  }

  console.log("\nDeployment completed!");
  console.log("\nNext steps:");
  console.log("1. Set initial volatility using updateVolatility()");
  console.log("2. Approve tokens (WETH & USDC) for the contract");
  console.log("3. Create initial position using rebalancePosition()");
  console.log("4. Monitor performance using getPerformanceMetrics()");
}

main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error(error);
    process.exit(1);
  });
