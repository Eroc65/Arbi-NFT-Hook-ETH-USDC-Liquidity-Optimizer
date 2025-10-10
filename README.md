# Arbi-NFT-Hook-ETH-USDC-Liquidity-Optimizer

An automated NFT LP (Liquidity Provider) hook for the Arbitrum network focused on ETH/USDC. It intelligently manages Uniswap V3 positions by auto-collecting fees, optimizing pool/fee-tier selection, and monitoring volatility to rebalance within target bands—maximizing net returns while reducing out-of-range time and limiting drawdowns.

## 🚀 Features

### Core Functionality
- **Auto-Fee Collection**: Automatically collects trading fees when time or value thresholds are met
- **Pool/Fee-Tier Optimization**: Dynamically selects optimal fee tiers (0.05%, 0.3%, 1%) based on market volatility
- **Volatility-Adjusted Ranges**: Adapts position ranges (±2%, ±5%, ±10%) based on real-time market conditions
- **Smart Rebalancing**: Minimizes out-of-range periods while controlling rebalancing costs

### Safety Guardrails
- **Gas Price Limits**: Prevents rebalancing during network congestion (default: max 5 gwei)
- **Slippage Protection**: Limits trade slippage to protect against MEV (default: max 1%)
- **Drawdown Limits**: Automatic emergency stop if losses exceed threshold (default: max 10%)
- **Emergency Stop**: Manual override for high-risk situations

### Performance Optimization
- **Multi-Tier Strategy**: Switches between three fee tiers based on volatility
- **Range Optimization**: Balances fee capture vs. rebalancing costs
- **Net Return Focus**: Maximizes returns after accounting for gas and slippage costs

## 📋 Requirements

- Node.js v16 or higher
- npm or yarn
- Arbitrum RPC access
- Private key with ETH for deployment

## 🛠️ Installation

```bash
# Clone the repository
git clone https://github.com/Eroc65/Arbi-NFT-Hook-ETH-USDC-Liquidity-Optimizer.git
cd Arbi-NFT-Hook-ETH-USDC-Liquidity-Optimizer

# Install Foundry (if not already installed)
curl -L https://foundry.paradigm.xyz | bash
foundryup

# Compile contracts
forge build

# Run tests
forge test -vv
```

## Testing

```bash
# Run all tests
forge test

# Run with verbosity
forge test -vv

# Run specific test file
forge test --match-path test/ArbiNFTHook.t.sol -vv

# Run with gas reporting
forge test --gas-report
```

## Deployment

### Arbitrum Mainnet

1. Set up environment variables:

```bash
export PRIVATE_KEY="your_private_key"
export ARBITRUM_RPC_URL="https://arb1.arbitrum.io/rpc"
export ARBISCAN_API_KEY="your_arbiscan_key"
```

2. Deploy contracts:

```bash
forge script script/Deploy.s.sol:DeployScript \
    --rpc-url $ARBITRUM_RPC_URL \
    --broadcast \
    --verify
```

3. Deployment addresses will be saved to `deployments/arbitrum.txt`

### Arbitrum Goerli (Testnet)

```bash
export ARBITRUM_RPC_URL="https://goerli-rollup.arbitrum.io/rpc"

forge script script/Deploy.s.sol:DeployScript \
    --rpc-url $ARBITRUM_RPC_URL \
    --broadcast
```

## Usage

### For Liquidity Providers

1. **Add Liquidity**: Add liquidity to ETH/USDC pool with the hook enabled
2. **Automatic Optimization**: The hook will automatically:
   - Collect fees after swaps
   - Monitor position range vs current price
   - Rebalance when approaching range boundaries
   - Optimize fee tier based on volatility

3. **Manual Operations** (optional):
```solidity
// Manually trigger fee collection
hook.collectFees();

// Manually trigger rebalance (if needed)
hook.rebalancePosition();
```

### Configuration Updates

```solidity
ArbiNFTHook.Config memory newConfig = ArbiNFTHook.Config({
    minFeeTier: 100,
    maxFeeTier: 10000,
    maxGasPrice: 0.1 gwei,
    maxSlippage: 50,  // 0.5%
    maxDrawdown: 1500, // 15%
    volatilityWindow: 12 hours,
    rebalanceThreshold: 300 // 3%
});

hook.updateConfig(newConfig);
```

## How It Works

### Fee Collection
- Triggered automatically after swaps
- Collects all accumulated fees
- Updates position fee tracking

### Fee Tier Selection
1. Calculates current volatility from price history
2. Scores each fee tier (0.01%, 0.05%, 0.3%, 1%)
3. Selects tier with highest score based on:
   - Volatility match (high vol → high fees)
   - Historical utilization rate
   - Volume and fee generation

### Range Adjustment
1. Monitors current price vs position range
2. Triggers rebalance when price approaches boundaries (5% threshold)
3. Calculates new optimal range based on volatility:
   - High volatility (>100): Wide range (±40%)
   - Medium volatility (50-100): Medium range (±20%)
   - Low volatility (<50): Tight range (±10%)
4. Enforces drawdown protection
5. Updates position with new range

### Volatility Calculation
- Records price snapshots every 15 minutes
- Maintains 24-hour rolling window (96 observations)
- Calculates percentage price changes
- Computes realized volatility (annualized)

## Risk Considerations

⚠️ **Important**: This system is designed for active liquidity management and includes several risk factors:

1. **Impermanent Loss**: Concentrated liquidity positions are subject to IL
2. **Rebalancing Costs**: Frequent rebalancing incurs gas costs
3. **Slippage**: Position adjustments may incur slippage
4. **Smart Contract Risk**: Unaudited code, use at your own risk
5. **Market Risk**: Rapid price movements may result in out-of-range positions

## Gas Optimization

Built specifically for Arbitrum's low gas environment:
- Efficient storage layout
- Batch operations where possible
- Gas price guardrails (0.1 gwei default)
- Optimized volatility calculations

## Development

### Project Structure

```
├── src/
│   ├── ArbiNFTHook.sol          # Main hook implementation
│   ├── VolatilityOracle.sol     # Price volatility tracking
│   ├── FeeOptimizer.sol         # Fee tier optimization
│   ├── interfaces/              # Contract interfaces
│   ├── types/                   # Custom types
│   ├── libraries/               # Shared libraries
│   └── base/                    # Base contracts
├── test/
│   ├── ArbiNFTHook.t.sol       # Hook tests
│   ├── VolatilityOracle.t.sol  # Oracle tests
│   └── FeeOptimizer.t.sol      # Optimizer tests
├── script/
│   └── Deploy.s.sol            # Deployment script
└── foundry.toml                # Foundry configuration
```

### Contributing

Contributions are welcome! Please:
1. Fork the repository
2. Create a feature branch
3. Add tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## License

MIT License - see LICENSE file for details

## Disclaimer

This software is provided "as is" without warranty of any kind. Use at your own risk. The contracts have not been audited. Do not use with funds you cannot afford to lose.

## Contact

- GitHub: [@Eroc65](https://github.com/Eroc65)
- Issues: [GitHub Issues](https://github.com/Eroc65/Arbi-NFT-Hook-ETH-USDC-Liquidity-Optimizer/issues)

## Acknowledgments

- Uniswap v4 team for the hooks framework
- Arbitrum team for the L2 platform
- Foundry team for the development toolkit
