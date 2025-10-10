# Usage Examples

This document provides practical examples for using the Arbi NFT Hook system.

## Basic Usage

### 1. Adding Liquidity with Hook Enabled

```solidity
// Create pool key with hook
PoolKey memory key = PoolKey({
    currency0: Currency.wrap(ETH_ADDRESS),
    currency1: Currency.wrap(USDC_ADDRESS),
    fee: 3000, // 0.3%
    tickSpacing: 60,
    hooks: IHooks(HOOK_ADDRESS)
});

// Define liquidity parameters
IPoolManager.ModifyLiquidityParams memory params = IPoolManager.ModifyLiquidityParams({
    tickLower: -1000,
    tickUpper: 1000,
    liquidityDelta: 1000000, // Amount of liquidity
    salt: bytes32(0)
});

// Add liquidity through PoolManager
poolManager.modifyLiquidity(key, params, "");
```

### 2. Manual Fee Collection

```solidity
// Get hook instance
ArbiNFTHook hook = ArbiNFTHook(HOOK_ADDRESS);

// Collect fees manually
hook.collectFees();

// Check collected fees
(,,,uint256 feesCollected,,) = hook.positions(msg.sender);
console.log("Fees collected:", feesCollected);
```

### 3. Manual Position Rebalance

```solidity
ArbiNFTHook hook = ArbiNFTHook(HOOK_ADDRESS);

// Check if rebalance is needed
// Note: Will revert if conditions not met
hook.rebalancePosition();
```

## Advanced Usage

### 4. Configuring Custom Parameters

```solidity
// Create custom configuration
ArbiNFTHook.Config memory config = ArbiNFTHook.Config({
    minFeeTier: 500,           // 0.05% minimum
    maxFeeTier: 5000,          // 0.5% maximum
    maxGasPrice: 0.5 gwei,     // Higher gas tolerance
    maxSlippage: 50,           // 0.5% slippage
    maxDrawdown: 1500,         // 15% max drawdown
    volatilityWindow: 12 hours,// Shorter volatility window
    rebalanceThreshold: 300    // Rebalance at 3% from boundary
});

// Update hook configuration
hook.updateConfig(config);
```

### 5. Monitoring Position Status

```solidity
ArbiNFTHook hook = ArbiNFTHook(HOOK_ADDRESS);

// Get position details
(
    uint128 liquidity,
    int24 tickLower,
    int24 tickUpper,
    uint256 feesCollected,
    uint256 lastRebalance,
    uint24 currentFeeTier
) = hook.positions(msg.sender);

console.log("Position Info:");
console.log("  Liquidity:", liquidity);
console.log("  Range:", tickLower, "to", tickUpper);
console.log("  Fees Collected:", feesCollected);
console.log("  Last Rebalance:", lastRebalance);
console.log("  Current Fee Tier:", currentFeeTier);
```

### 6. Using Volatility Oracle

```solidity
VolatilityOracle oracle = VolatilityOracle(ORACLE_ADDRESS);

// Get current volatility (1 hour window)
uint256 currentVol = oracle.getCurrentVolatility();
console.log("Current volatility:", currentVol, "bps");

// Get longer-term volatility (24 hour window)
uint256 dailyVol = oracle.getRealizedVolatility(24 hours);
console.log("24h volatility:", dailyVol, "bps");

// Record new price observation (called by system, but can be manual)
uint256 currentPrice = getCurrentETHUSDCPrice(); // Your price feed
oracle.observe(currentPrice);
```

### 7. Optimizing Fee Tier

```solidity
FeeOptimizer optimizer = FeeOptimizer(OPTIMIZER_ADDRESS);

// Calculate optimal fee tier
(uint24 optimalTier, uint256 expectedAPR) = optimizer.calculateOptimalFeeTier();
console.log("Optimal fee tier:", optimalTier);
console.log("Expected APR:", expectedAPR, "bps");

// Update fee tier statistics (typically called by hook)
optimizer.updateFeeTierStats(
    3000,      // Fee tier (0.3%)
    1000000e18,// Volume
    3000e18,   // Fees collected
    8500       // Utilization rate (85%)
);

// Get tier statistics
(
    uint256 totalVolume,
    uint256 totalFees,
    uint256 utilizationRate,
    uint256 lastUpdate
) = optimizer.getFeeTierStats(3000);
```

## Integration Examples

### 8. Frontend Integration (JavaScript/TypeScript)

```javascript
import { ethers } from 'ethers';

// Connect to Arbitrum
const provider = new ethers.providers.JsonRpcProvider(
  'https://arb1.arbitrum.io/rpc'
);

// Load contract
const hookABI = [...]; // Load from artifacts
const hook = new ethers.Contract(HOOK_ADDRESS, hookABI, provider);

// Monitor position
async function monitorPosition(userAddress) {
  const position = await hook.positions(userAddress);
  
  console.log({
    liquidity: position.liquidity.toString(),
    tickLower: position.tickLower,
    tickUpper: position.tickUpper,
    feesCollected: ethers.utils.formatEther(position.feesCollected),
    lastRebalance: new Date(position.lastRebalance * 1000),
    currentFeeTier: position.currentFeeTier
  });
}

// Listen for events
hook.on('PositionRebalanced', (owner, newTickLower, newTickUpper) => {
  console.log(`Position rebalanced for ${owner}`);
  console.log(`New range: ${newTickLower} to ${newTickUpper}`);
});

hook.on('FeesCollected', (owner, amount) => {
  console.log(`Fees collected for ${owner}: ${ethers.utils.formatEther(amount)}`);
});
```

### 9. Automated Bot (Node.js)

```javascript
const cron = require('node-cron');

// Check positions every hour
cron.schedule('0 * * * *', async () => {
  const positions = await getUserPositions(); // Your logic
  
  for (const position of positions) {
    try {
      // Try to rebalance if needed
      const tx = await hook.connect(signer).rebalancePosition();
      await tx.wait();
      console.log(`Rebalanced position for ${position.owner}`);
    } catch (error) {
      // Rebalance not needed or failed
      console.log(`Rebalance skipped: ${error.message}`);
    }
  }
});

// Collect fees after each swap
provider.on('block', async (blockNumber) => {
  // Monitor for swaps in our pool
  const events = await hook.queryFilter(
    hook.filters.AfterSwap(),
    blockNumber,
    blockNumber
  );
  
  if (events.length > 0) {
    // Collect fees
    const tx = await hook.connect(signer).collectFees();
    await tx.wait();
  }
});
```

### 10. Price Oracle Integration

```solidity
// Example: Using Chainlink price feed to update volatility oracle
import "@chainlink/contracts/src/v0.8/interfaces/AggregatorV3Interface.sol";

contract PriceFeeder {
    VolatilityOracle public oracle;
    AggregatorV3Interface public priceFeed;
    uint256 public lastUpdate;
    
    constructor(address _oracle, address _priceFeed) {
        oracle = VolatilityOracle(_oracle);
        priceFeed = AggregatorV3Interface(_priceFeed);
    }
    
    function updatePrice() external {
        require(
            block.timestamp >= lastUpdate + 15 minutes,
            "Update too frequent"
        );
        
        (, int256 price,,,) = priceFeed.latestRoundData();
        require(price > 0, "Invalid price");
        
        // Convert to 1e18 scale
        uint256 scaledPrice = uint256(price) * 1e10; // Chainlink uses 8 decimals
        
        oracle.observe(scaledPrice);
        lastUpdate = block.timestamp;
    }
}
```

## Testing Examples

### 11. Foundry Test Example

```solidity
// test/Integration.t.sol
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {ArbiNFTHook} from "../src/ArbiNFTHook.sol";

contract IntegrationTest is Test {
    ArbiNFTHook hook;
    address alice = address(0x1);
    
    function setUp() public {
        // Deploy hook
        hook = new ArbiNFTHook(poolManager, config);
        
        // Give Alice some tokens
        vm.deal(alice, 10 ether);
    }
    
    function testAddLiquidityAndRebalance() public {
        vm.startPrank(alice);
        
        // Add liquidity
        poolManager.modifyLiquidity(key, params, "");
        
        // Check position created
        (uint128 liquidity,,,,,) = hook.positions(alice);
        assertTrue(liquidity > 0);
        
        // Simulate price movement
        vm.warp(block.timestamp + 2 hours);
        
        // Force rebalance
        hook.rebalancePosition();
        
        // Verify new range
        (, int24 newTickLower, int24 newTickUpper,,,) = hook.positions(alice);
        // Assert new range is optimal
        
        vm.stopPrank();
    }
}
```

## Common Patterns

### 12. Safe Withdrawal Pattern

```solidity
function withdrawLiquidity(uint256 amount) external {
    // First collect any pending fees
    hook.collectFees();
    
    // Then remove liquidity
    IPoolManager.ModifyLiquidityParams memory params = IPoolManager.ModifyLiquidityParams({
        tickLower: position.tickLower,
        tickUpper: position.tickUpper,
        liquidityDelta: -int256(amount),
        salt: bytes32(0)
    });
    
    poolManager.modifyLiquidity(key, params, "");
}
```

### 13. Monitoring Health

```solidity
function checkPositionHealth(address user) external view returns (
    bool inRange,
    uint256 utilizationRate,
    uint256 feeAPR
) {
    (
        uint128 liquidity,
        int24 tickLower,
        int24 tickUpper,
        uint256 feesCollected,
        uint256 lastRebalance,
    ) = hook.positions(user);
    
    // Get current tick from pool
    int24 currentTick = getCurrentTick();
    
    // Check if in range
    inRange = currentTick >= tickLower && currentTick <= tickUpper;
    
    // Calculate utilization (time in range)
    uint256 totalTime = block.timestamp - lastRebalance;
    utilizationRate = inRange ? 10000 : 0; // 100% or 0%
    
    // Estimate APR
    feeAPR = (feesCollected * 365 days * 10000) / (liquidity * totalTime);
    
    return (inRange, utilizationRate, feeAPR);
}
```

## Error Handling

### 14. Handling Common Errors

```solidity
function safeRebalance() external {
    try hook.rebalancePosition() {
        emit RebalanceSuccess(msg.sender);
    } catch Error(string memory reason) {
        if (keccak256(bytes(reason)) == keccak256("Rebalance not needed")) {
            // Expected - position still healthy
            emit RebalanceSkipped(msg.sender);
        } else if (keccak256(bytes(reason)) == keccak256("Gas price too high")) {
            // Wait for lower gas
            emit RebalanceDelayed(msg.sender, "high gas");
        } else {
            // Unexpected error
            emit RebalanceFailed(msg.sender, reason);
        }
    }
}
```

## Production Checklist

Before deploying to production:

- [ ] Test on Arbitrum Goerli testnet
- [ ] Monitor gas costs
- [ ] Set conservative parameters initially
- [ ] Verify all contract addresses
- [ ] Test emergency withdrawal
- [ ] Set up monitoring and alerts
- [ ] Document deployment addresses
- [ ] Backup private keys securely
- [ ] Have incident response plan
- [ ] Consider insurance options
