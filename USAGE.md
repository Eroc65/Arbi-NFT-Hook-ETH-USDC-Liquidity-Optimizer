# NFT LP Hook Usage Guide

## Overview

The NFT LP Hook is an automated liquidity management system for Uniswap V3 on Arbitrum, specifically designed for ETH/USDC pools. It provides:

- **Auto-fee collection**: Automatically collects trading fees when thresholds are met
- **Pool/fee-tier optimization**: Selects optimal fee tiers (0.05%, 0.3%, 1%) based on market conditions
- **Volatility-adjusted ranges**: Dynamically adjusts price ranges based on market volatility
- **Comprehensive guardrails**: Gas limits, slippage protection, and drawdown limits

## Key Features

### 1. Auto-Fee Collection

The contract automatically collects fees when:
- Time interval threshold is met (default: 1 day)
- Accumulated fee value exceeds minimum threshold (default: 0.001 ETH)

```solidity
function collectFees() external returns (uint256 amount0, uint256 amount1)
```

### 2. Fee Tier Optimization

The system selects optimal fee tiers based on volatility:

| Volatility Level | Fee Tier | Rationale |
|-----------------|----------|-----------|
| Low (< 5%) | 0.05% (500) | Lower fees attract more volume in stable markets |
| Medium (5-20%) | 0.30% (3000) | Standard fee tier for moderate volatility |
| High (> 20%) | 1.00% (10000) | Higher fees compensate for increased IL risk |

```solidity
function optimizeFeeTier() public view returns (uint24 optimalFeeTier)
```

### 3. Volatility-Adjusted Ranges

Price ranges adapt to market conditions:

| Volatility | Range Width | Purpose |
|-----------|-------------|---------|
| Low | ±2% | Tight range maximizes fee capture in stable markets |
| Medium | ±5% | Balanced approach for normal volatility |
| High | ±10% | Wide range reduces rebalancing frequency |

```solidity
function calculateOptimalRange() public view returns (uint256 rangeBps)
```

### 4. Guardrails

Protection mechanisms ensure safe operations:

- **Gas Limit**: Max 5 gwei (configurable) - prevents expensive rebalancing
- **Slippage Protection**: Max 1% slippage (configurable) - protects against MEV
- **Drawdown Limit**: Max 10% drawdown (configurable) - stops operations if losses exceed limit

```solidity
function updateGuardrails(
    uint256 _maxGasPrice,
    uint256 _maxSlippageBps,
    uint256 _maxDrawdownBps
) external onlyOwner
```

## Deployment

### Prerequisites

1. Node.js v16+ and npm
2. Hardhat development environment
3. Arbitrum RPC URL
4. Private key with ETH for deployment

### Installation

```bash
npm install
```

### Deploy to Arbitrum

```bash
# Set environment variables
export ARBITRUM_RPC_URL="your_rpc_url"
export PRIVATE_KEY="your_private_key"
export ARBISCAN_API_KEY="your_arbiscan_key" # Optional, for verification

# Deploy
npm run deploy
```

## Usage

### Initial Setup

1. **Deploy the contract**
```bash
npx hardhat run scripts/deploy.js --network arbitrum
```

2. **Set initial volatility**
```javascript
await nftLPHook.updateVolatility(10); // 10% volatility
```

3. **Approve tokens**
```javascript
await weth.approve(nftLPHookAddress, ethers.MaxUint256);
await usdc.approve(nftLPHookAddress, ethers.MaxUint256);
```

4. **Create initial position**
```javascript
const currentTick = await getPoolCurrentTick();
const tickLower = currentTick - 1000;
const tickUpper = currentTick + 1000;
await nftLPHook.rebalancePosition(tickLower, tickUpper);
```

### Monitoring

**Check current position:**
```javascript
const position = await nftLPHook.getCurrentPosition();
console.log("Token ID:", position.tokenId);
console.log("Fee Tier:", position.feeTier);
console.log("Tick Range:", position.tickLower, "-", position.tickUpper);
```

**Check performance metrics:**
```javascript
const metrics = await nftLPHook.getPerformanceMetrics();
console.log("Fees Collected:", metrics.feesCollected);
console.log("Current Drawdown:", metrics.drawdownBps / 100, "%");
```

### Maintenance Operations

**Update volatility (should be done regularly):**
```javascript
// Calculate volatility from recent price data
const volatility = calculateVolatility(recentPrices);
await nftLPHook.updateVolatility(volatility);
```

**Collect fees manually:**
```javascript
await nftLPHook.collectFees();
```

**Rebalance position:**
```javascript
// Get optimal range based on current volatility
const rangeBps = await nftLPHook.calculateOptimalRange();
const newTickLower = calculateTick(currentPrice, rangeBps, false);
const newTickUpper = calculateTick(currentPrice, rangeBps, true);
await nftLPHook.rebalancePosition(newTickLower, newTickUpper);
```

**Update guardrails:**
```javascript
await nftLPHook.updateGuardrails(
    ethers.parseUnits("10", "gwei"), // Max gas price
    150, // Max slippage: 1.5%
    1500 // Max drawdown: 15%
);
```

### Emergency Procedures

**Emergency stop:**
```javascript
await nftLPHook.emergencyStop("High volatility event");
```

This will:
1. Collect all pending fees
2. Remove all liquidity
3. Stop all operations

## Architecture

### Contract Structure

```
NFTLPHook (Main Contract)
├── Auto-fee collection mechanism
├── Fee tier optimization logic
├── Volatility-based range calculation
├── Position rebalancing
└── Guardrail enforcement

Interfaces
├── INonfungiblePositionManager (Uniswap V3)
└── IUniswapV3Pool

Libraries
├── VolatilityOracle (Volatility calculations)
└── TickMath (Tick calculations)
```

### Integration Points

1. **Uniswap V3 Position Manager** (`0xC36442b4a4522E871399CD717aBDD847Ab11FE88`)
   - Manages NFT positions
   - Handles liquidity operations

2. **Uniswap V3 Pools** (Arbitrum)
   - ETH/USDC 0.05%: `0xC6962004f452bE9203591991D15f6b388e09E8D0`
   - ETH/USDC 0.30%: `0xC31E54c7a869B9FcBEcc14363CF510d1c41fa443`

3. **Tokens**
   - WETH: `0x82aF49447D8a07e3bd95BD0d56f35241523fBab1`
   - USDC: `0xaf88d065e77c8cC2239327C5EDb3A432268e5831`

## Testing

Run the test suite:

```bash
npm test
```

Tests cover:
- Deployment and initialization
- Volatility management
- Fee tier optimization
- Guardrail enforcement
- Position management
- Emergency procedures

## Security Considerations

1. **Owner-only functions**: Critical operations require owner privileges
2. **Reentrancy protection**: ReentrancyGuard on state-changing functions
3. **Gas price checks**: Prevents expensive operations during network congestion
4. **Slippage protection**: Limits losses from unfavorable trades
5. **Drawdown limits**: Automatic safety stops if losses exceed threshold

## Best Practices

1. **Regular volatility updates**: Update at least hourly for accurate range management
2. **Monitor gas prices**: Adjust max gas price based on network conditions
3. **Track performance**: Regularly check metrics to ensure optimal operation
4. **Conservative guardrails**: Start with tight limits and adjust based on experience
5. **Emergency preparedness**: Have procedures ready for high-volatility events

## Troubleshooting

### "Gas price too high" error
- Network congestion is high
- Wait for gas prices to normalize or increase `maxGasPrice`

### "Collection threshold not met"
- Not enough time has passed or fees are insufficient
- Wait for more time/fees or adjust thresholds

### "Drawdown limit exceeded"
- Position has lost more than allowed
- Review market conditions and consider emergency stop

### "Update too frequent"
- Trying to update volatility too soon
- Wait for the update interval to pass

## Gas Optimization

The contract is optimized for gas efficiency:
- Batch operations where possible
- Minimal storage reads/writes
- Efficient calculation methods
- Gas limit guardrails prevent expensive operations

## Future Enhancements

Potential improvements:
1. Multi-pool support (multiple trading pairs)
2. Advanced volatility models (GARCH, implied volatility)
3. Machine learning-based optimization
4. Cross-chain liquidity management
5. Automated bot integration for hands-free operation

## Support

For issues, questions, or contributions, please open an issue on the GitHub repository.

## License

MIT License - See LICENSE file for details
