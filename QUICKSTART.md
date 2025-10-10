# Quick Start Guide

Get started with the Arbi NFT Hook in 5 minutes!

## Prerequisites

- Basic understanding of Uniswap v3/v4
- Familiarity with Solidity and smart contracts
- Arbitrum wallet with some ETH and USDC
- Foundry installed (for development)

## Installation

### 1. Install Foundry

```bash
curl -L https://foundry.paradigm.xyz | bash
foundryup
```

### 2. Clone Repository

```bash
git clone https://github.com/Eroc65/Arbi-NFT-Hook-ETH-USDC-Liquidity-Optimizer.git
cd Arbi-NFT-Hook-ETH-USDC-Liquidity-Optimizer
```

### 3. Build Contracts

```bash
forge build
```

### 4. Run Tests

```bash
forge test -vv
```

## Quick Deploy (Testnet)

### 1. Set Environment Variables

```bash
# Copy example env
cp .env.example .env

# Edit .env with your values
export PRIVATE_KEY="your_private_key"
export ARBITRUM_GOERLI_RPC_URL="https://goerli-rollup.arbitrum.io/rpc"
```

### 2. Deploy to Arbitrum Goerli

```bash
make deploy-testnet
```

### 3. Note Deployment Addresses

Addresses will be saved in `deployments/arbitrum.txt`

## Using the Hook

### Basic Liquidity Position

```solidity
// 1. Create pool key with hook enabled
PoolKey memory key = PoolKey({
    currency0: Currency.wrap(ETH_ADDRESS),
    currency1: Currency.wrap(USDC_ADDRESS),
    fee: 3000,
    tickSpacing: 60,
    hooks: IHooks(HOOK_ADDRESS)
});

// 2. Add liquidity
IPoolManager.ModifyLiquidityParams memory params = IPoolManager.ModifyLiquidityParams({
    tickLower: -1000,
    tickUpper: 1000,
    liquidityDelta: 1000000,
    salt: bytes32(0)
});

poolManager.modifyLiquidity(key, params, "");
```

### Check Position

```solidity
ArbiNFTHook hook = ArbiNFTHook(HOOK_ADDRESS);

(
    uint128 liquidity,
    int24 tickLower,
    int24 tickUpper,
    uint256 feesCollected,
    ,
) = hook.positions(msg.sender);

console.log("Liquidity:", liquidity);
console.log("Range:", tickLower, "to", tickUpper);
console.log("Fees:", feesCollected);
```

### Manual Fee Collection

```solidity
hook.collectFees();
```

### Manual Rebalance

```solidity
hook.rebalancePosition();
```

## Configuration

### Default Settings

```solidity
Config({
    minFeeTier: 100,           // 0.01%
    maxFeeTier: 10000,         // 1%
    maxGasPrice: 0.1 gwei,     // Arbitrum optimized
    maxSlippage: 100,          // 1%
    maxDrawdown: 2000,         // 20%
    volatilityWindow: 24 hours,
    rebalanceThreshold: 500    // 5%
})
```

### Update Configuration

```solidity
ArbiNFTHook.Config memory newConfig = ArbiNFTHook.Config({
    minFeeTier: 500,
    maxFeeTier: 5000,
    maxGasPrice: 0.5 gwei,
    maxSlippage: 50,
    maxDrawdown: 1500,
    volatilityWindow: 12 hours,
    rebalanceThreshold: 300
});

hook.updateConfig(newConfig);
```

## Common Use Cases

### 1. Conservative LP (Low Risk)

```solidity
Config({
    minFeeTier: 100,
    maxFeeTier: 3000,          // Max 0.3%
    maxGasPrice: 0.1 gwei,
    maxSlippage: 50,           // 0.5%
    maxDrawdown: 1000,         // 10%
    volatilityWindow: 48 hours,// Longer window
    rebalanceThreshold: 200    // Rebalance earlier
})
```

### 2. Aggressive LP (Higher Returns)

```solidity
Config({
    minFeeTier: 500,
    maxFeeTier: 10000,         // Up to 1%
    maxGasPrice: 1 gwei,
    maxSlippage: 200,          // 2%
    maxDrawdown: 3000,         // 30%
    volatilityWindow: 12 hours,// Shorter window
    rebalanceThreshold: 800    // Less frequent rebalance
})
```

### 3. Balanced Approach (Default)

Use the default configuration - tested and balanced for most scenarios.

## Monitoring

### Frontend Integration

```javascript
// Connect to hook
const hook = new ethers.Contract(HOOK_ADDRESS, HOOK_ABI, provider);

// Monitor events
hook.on('PositionRebalanced', (owner, tickLower, tickUpper) => {
  console.log(`Rebalanced: ${tickLower} to ${tickUpper}`);
});

hook.on('FeesCollected', (owner, amount) => {
  console.log(`Fees: ${ethers.utils.formatEther(amount)}`);
});

// Check position status
const position = await hook.positions(address);
```

### Automated Monitoring

```javascript
// Check every hour
setInterval(async () => {
  const position = await hook.positions(myAddress);
  
  if (position.liquidity > 0) {
    console.log('Position active');
    
    // Try to rebalance if needed
    try {
      await hook.rebalancePosition();
      console.log('Rebalanced!');
    } catch (e) {
      console.log('No rebalance needed');
    }
  }
}, 3600000); // 1 hour
```

## Troubleshooting

### Build Errors

```bash
# Clean and rebuild
forge clean
forge build
```

### Test Failures

```bash
# Run with verbose output
forge test -vvv

# Run specific test
forge test --match-test testName -vvv
```

### Deployment Issues

```bash
# Check RPC connection
curl $ARBITRUM_GOERLI_RPC_URL \
  -X POST \
  -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","method":"eth_blockNumber","params":[],"id":1}'

# Verify private key is set
echo $PRIVATE_KEY
```

### Gas Price Too High

```bash
# Increase maxGasPrice in config
hook.updateConfig(newConfigWithHigherGas);
```

### Rebalance Not Triggering

Possible reasons:
- Cooldown period (1 hour) not elapsed
- Position still well within range
- Gas price exceeds limit

## Next Steps

1. **Read Documentation**: Check [README.md](README.md) for detailed info
2. **Study Examples**: See [EXAMPLES.md](EXAMPLES.md) for more patterns
3. **Review Architecture**: Understand the system in [ARCHITECTURE.md](ARCHITECTURE.md)
4. **Check Security**: Read [SECURITY.md](SECURITY.md) before mainnet
5. **Test Thoroughly**: Deploy to testnet first, test all scenarios
6. **Start Small**: Begin with small amounts on mainnet
7. **Monitor Actively**: Watch your positions regularly

## Support

### Resources
- 📖 [Full Documentation](README.md)
- 🏗️ [Architecture Guide](ARCHITECTURE.md)
- 🔒 [Security Policy](SECURITY.md)
- 💡 [Usage Examples](EXAMPLES.md)
- 🤝 [Contributing](CONTRIBUTING.md)

### Get Help
- 🐛 [Report Bug](https://github.com/Eroc65/Arbi-NFT-Hook-ETH-USDC-Liquidity-Optimizer/issues)
- 💬 [Ask Question](https://github.com/Eroc65/Arbi-NFT-Hook-ETH-USDC-Liquidity-Optimizer/discussions)
- 🔐 [Security Issue](SECURITY.md)

## Production Checklist

Before using real funds:

- [ ] Test on Arbitrum Goerli testnet
- [ ] Understand all risks (see [SECURITY.md](SECURITY.md))
- [ ] Review contract code
- [ ] Start with small amounts
- [ ] Set conservative parameters
- [ ] Monitor positions actively
- [ ] Have exit strategy ready
- [ ] Keep emergency funds available

## Best Practices

✅ **DO**
- Test on testnet first
- Start with small amounts
- Monitor gas prices
- Check pool liquidity
- Review transactions before signing
- Keep private keys secure
- Diversify positions
- Have exit plan

❌ **DON'T**
- Use funds you can't afford to lose
- Deploy to mainnet without testing
- Ignore gas price warnings
- Set extreme parameters
- Leave positions unmonitored
- Share private keys
- Put all funds in one position
- Panic during volatility

## Quick Reference

### Important Addresses (Testnet)

```
Network: Arbitrum Goerli
ETH: 0x... (wrapped ETH)
USDC: 0x... (test USDC)
Hook: Deploy yourself
Oracle: Deploy yourself
Optimizer: Deploy yourself
```

### Default Parameters

- Fee Tiers: 0.01%, 0.05%, 0.3%, 1%
- Max Gas: 0.1 gwei
- Max Slippage: 1%
- Max Drawdown: 20%
- Rebalance Threshold: 5%
- Cooldown: 1 hour

### Useful Commands

```bash
# Build
make build

# Test
make test

# Deploy testnet
make deploy-testnet

# Deploy mainnet
make deploy-mainnet

# Format code
make fmt

# Gas report
make test-gas
```

---

Ready to start? Deploy to testnet and experiment! 🚀
