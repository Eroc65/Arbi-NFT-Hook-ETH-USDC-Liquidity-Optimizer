/**
 * Example Usage Script for NFT LP Hook
 * 
 * This script demonstrates how to interact with the deployed NFTLPHook contract
 * on Arbitrum. It shows common operations like initialization, monitoring,
 * and rebalancing.
 */

const { ethers } = require("hardhat");

// Contract addresses on Arbitrum
const NFTLP_HOOK_ADDRESS = "0x..."; // Replace with deployed address
const WETH_ADDRESS = "0x82aF49447D8a07e3bd95BD0d56f35241523fBab1";
const USDC_ADDRESS = "0xaf88d065e77c8cC2239327C5EDb3A432268e5831";

async function main() {
  const [owner] = await ethers.getSigners();
  console.log("Using account:", owner.address);

  // Get contract instance
  const nftLPHook = await ethers.getContractAt("NFTLPHook", NFTLP_HOOK_ADDRESS);
  
  // ============================================
  // 1. INITIAL SETUP
  // ============================================
  console.log("\n=== Initial Setup ===");
  
  // Set initial volatility (e.g., 10% based on recent market data)
  console.log("Setting initial volatility to 10%...");
  const volatilityTx = await nftLPHook.updateVolatility(10);
  await volatilityTx.wait();
  console.log("✓ Volatility set");

  // Approve tokens for the contract
  console.log("\nApproving tokens...");
  const weth = await ethers.getContractAt("IERC20", WETH_ADDRESS);
  const usdc = await ethers.getContractAt("IERC20", USDC_ADDRESS);
  
  const wethApproveTx = await weth.approve(NFTLP_HOOK_ADDRESS, ethers.MaxUint256);
  await wethApproveTx.wait();
  console.log("✓ WETH approved");
  
  const usdcApproveTx = await usdc.approve(NFTLP_HOOK_ADDRESS, ethers.MaxUint256);
  await usdcApproveTx.wait();
  console.log("✓ USDC approved");

  // ============================================
  // 2. CHECK OPTIMAL PARAMETERS
  // ============================================
  console.log("\n=== Optimal Parameters ===");
  
  const optimalFeeTier = await nftLPHook.optimizeFeeTier();
  console.log("Optimal fee tier:", optimalFeeTier, `(${optimalFeeTier / 10000}%)`);
  
  const optimalRange = await nftLPHook.calculateOptimalRange();
  console.log("Optimal range:", optimalRange, `bps (±${optimalRange / 100}%)`);

  // ============================================
  // 3. CREATE INITIAL POSITION
  // ============================================
  console.log("\n=== Creating Initial Position ===");
  
  // In a real scenario, you would:
  // 1. Get current pool tick
  // 2. Calculate tick range using TickMath library
  // 3. Call rebalancePosition with calculated ticks
  
  // Example (with placeholder values):
  const currentTick = 0; // Would fetch from pool
  const tickLower = currentTick - 1000;
  const tickUpper = currentTick + 1000;
  
  console.log(`Creating position with ticks: ${tickLower} to ${tickUpper}`);
  // const rebalanceTx = await nftLPHook.rebalancePosition(tickLower, tickUpper);
  // await rebalanceTx.wait();
  // console.log("✓ Position created");

  // ============================================
  // 4. MONITOR CURRENT STATE
  // ============================================
  console.log("\n=== Current State ===");
  
  const position = await nftLPHook.getCurrentPosition();
  console.log("Position details:");
  console.log("  Token ID:", position.tokenId.toString());
  console.log("  Fee Tier:", position.feeTier.toString());
  console.log("  Tick Lower:", position.tickLower.toString());
  console.log("  Tick Upper:", position.tickUpper.toString());
  console.log("  Liquidity:", position.liquidity.toString());

  const metrics = await nftLPHook.getPerformanceMetrics();
  console.log("\nPerformance metrics:");
  console.log("  Fees Collected:", ethers.formatEther(metrics.feesCollected), "ETH equivalent");
  console.log("  Initial Liquidity:", metrics.initialValue.toString());
  console.log("  Current Liquidity:", metrics.currentValue.toString());
  console.log("  Drawdown:", metrics.drawdownBps.toString(), "bps");

  const guardrails = await nftLPHook.getGuardrails();
  console.log("\nGuardrails:");
  console.log("  Max Gas Price:", ethers.formatUnits(guardrails._maxGasPrice, "gwei"), "gwei");
  console.log("  Max Slippage:", guardrails._maxSlippageBps.toString(), "bps");
  console.log("  Max Drawdown:", guardrails._maxDrawdownBps.toString(), "bps");

  // ============================================
  // 5. COLLECT FEES (if threshold met)
  // ============================================
  console.log("\n=== Fee Collection ===");
  
  try {
    console.log("Attempting to collect fees...");
    const collectTx = await nftLPHook.collectFees();
    const receipt = await collectTx.wait();
    
    // Parse FeesCollected event
    const event = receipt.logs.find(log => {
      try {
        const parsed = nftLPHook.interface.parseLog(log);
        return parsed.name === "FeesCollected";
      } catch (e) {
        return false;
      }
    });
    
    if (event) {
      const parsed = nftLPHook.interface.parseLog(event);
      console.log("✓ Fees collected:");
      console.log("  Amount0:", ethers.formatEther(parsed.args.amount0));
      console.log("  Amount1:", ethers.formatUnits(parsed.args.amount1, 6)); // USDC has 6 decimals
    }
  } catch (error) {
    console.log("Fee collection not triggered:", error.message);
  }

  // ============================================
  // 6. UPDATE VOLATILITY (periodic task)
  // ============================================
  console.log("\n=== Volatility Update ===");
  
  // In production, you would:
  // 1. Fetch recent price data
  // 2. Calculate volatility using VolatilityOracle library
  // 3. Update the contract
  
  // Example with new volatility
  const newVolatility = 15; // 15%
  console.log(`Updating volatility to ${newVolatility}%...`);
  
  try {
    // Wait for update interval to pass first
    await ethers.provider.send("evm_increaseTime", [3600]); // 1 hour
    await ethers.provider.send("evm_mine");
    
    const updateTx = await nftLPHook.updateVolatility(newVolatility);
    await updateTx.wait();
    console.log("✓ Volatility updated");
    
    // Check if optimal parameters changed
    const newOptimalFeeTier = await nftLPHook.optimizeFeeTier();
    const newOptimalRange = await nftLPHook.calculateOptimalRange();
    console.log("New optimal fee tier:", newOptimalFeeTier);
    console.log("New optimal range:", newOptimalRange, "bps");
  } catch (error) {
    console.log("Volatility update failed:", error.message);
  }

  // ============================================
  // 7. REBALANCE POSITION (when needed)
  // ============================================
  console.log("\n=== Position Rebalancing ===");
  
  // Rebalance when:
  // - Volatility significantly changed
  // - Current price moved significantly
  // - Fee tier should change
  // - Position is out of range or close to it
  
  console.log("Checking if rebalancing is needed...");
  const shouldRebalance = await checkIfRebalanceNeeded(nftLPHook);
  
  if (shouldRebalance) {
    console.log("Rebalancing recommended");
    
    // Calculate new ticks based on current price and optimal range
    // const newTickLower = ...
    // const newTickUpper = ...
    
    // const rebalanceTx = await nftLPHook.rebalancePosition(newTickLower, newTickUpper);
    // await rebalanceTx.wait();
    // console.log("✓ Position rebalanced");
  } else {
    console.log("No rebalancing needed at this time");
  }

  // ============================================
  // 8. UPDATE GUARDRAILS (if needed)
  // ============================================
  console.log("\n=== Guardrail Update ===");
  
  // Adjust guardrails based on market conditions
  // Example: Increase max gas price during normal conditions
  const newMaxGasPrice = ethers.parseUnits("10", "gwei");
  const newMaxSlippageBps = 150; // 1.5%
  const newMaxDrawdownBps = 1500; // 15%
  
  console.log("Updating guardrails...");
  const guardrailTx = await nftLPHook.updateGuardrails(
    newMaxGasPrice,
    newMaxSlippageBps,
    newMaxDrawdownBps
  );
  await guardrailTx.wait();
  console.log("✓ Guardrails updated");

  // ============================================
  // 9. EMERGENCY PROCEDURES (if needed)
  // ============================================
  console.log("\n=== Emergency Procedures ===");
  
  // Emergency stop in case of:
  // - Smart contract vulnerability discovered
  // - Extreme market conditions
  // - Operational issues
  
  const shouldStop = false; // Would check conditions
  
  if (shouldStop) {
    console.log("Triggering emergency stop...");
    const stopTx = await nftLPHook.emergencyStop("Extreme volatility event");
    await stopTx.wait();
    console.log("✓ Emergency stop executed");
  } else {
    console.log("No emergency action needed");
  }

  console.log("\n=== Script Complete ===");
}

/**
 * Helper function to determine if rebalancing is needed
 */
async function checkIfRebalanceNeeded(nftLPHook) {
  // Get current position
  const position = await nftLPHook.getCurrentPosition();
  
  // Get optimal parameters
  const optimalFeeTier = await nftLPHook.optimizeFeeTier();
  const optimalRange = await nftLPHook.calculateOptimalRange();
  
  // Check if fee tier should change
  if (position.feeTier !== optimalFeeTier) {
    console.log("  → Fee tier should change");
    return true;
  }
  
  // Check if position range needs adjustment
  // (Would need to compare current range vs optimal range)
  // const currentRange = calculateCurrentRange(position);
  // if (Math.abs(currentRange - optimalRange) > THRESHOLD) {
  //   console.log("  → Range should be adjusted");
  //   return true;
  // }
  
  // Check if position is close to going out of range
  // (Would need to fetch current tick and compare)
  // if (isCloseToOutOfRange(position, currentTick)) {
  //   console.log("  → Position close to out of range");
  //   return true;
  // }
  
  return false;
}

// Run the script
main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error(error);
    process.exit(1);
  });
