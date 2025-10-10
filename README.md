# Arbi-NFT-Hook-ETH-USDC-Liquidity-Optimizer

An advanced NFT LP hook for the Arbitrum network focused on ETH/USDC liquidity provision. This system leverages Uniswap v4 hooks to automatically optimize liquidity positions, collect fees, and adjust ranges based on market volatility—maximizing net returns while maintaining strict risk controls.

## Features

### 🎯 Core Capabilities

- **Auto-Fee Collection**: Automatically collects accumulated fees from liquidity positions
- **Optimal Pool/Fee Tier Selection**: Dynamically selects the best fee tier (0.01%, 0.05%, 0.3%, 1%) based on current market conditions
- **Volatility-Adjusted Ranges**: Continuously monitors price volatility and adjusts position ranges to stay in-range
- **Gas Optimization**: Built for Arbitrum's low gas costs with configurable gas price limits
- **Slippage Protection**: Enforces maximum slippage tolerance on all operations
- **Drawdown Limits**: Prevents excessive position range narrowing that could lead to impermanent loss

### 🔐 Safety Guardrails

- **Maximum Gas Price**: Operations only execute when gas is below threshold
- **Slippage Controls**: Configurable maximum slippage (default: 1%)
- **Drawdown Protection**: Limits position range adjustments (default: max 20% reduction)
- **Rebalance Cooldown**: Prevents excessive rebalancing (minimum 1 hour between rebalances)
- **Price Deviation Threshold**: Only rebalances when position approaches range boundaries

## Architecture

### Smart Contracts

#### ArbiNFTHook.sol
Main hook contract implementing Uniswap v4 hook interface:
- Intercepts pool operations (swaps, liquidity modifications)
- Tracks position data and performance metrics
- Executes fee collection and rebalancing logic
- Enforces all safety guardrails

#### VolatilityOracle.sol
Tracks ETH/USDC price volatility:
- Maintains 24-hour price history (15-minute intervals)
- Calculates realized volatility over configurable windows
- Provides current and historical volatility metrics
- Uses efficient circular buffer for storage optimization

#### FeeOptimizer.sol
Determines optimal fee tier selection:
- Tracks volume and fees per tier
- Calculates utilization rates (time in-range)
- Scores fee tiers based on volatility and performance
- Estimates expected APR for each tier

### Key Parameters

```solidity
struct Config {
    uint24 minFeeTier;          // 100 = 0.01%
    uint24 maxFeeTier;          // 10000 = 1%
    uint256 maxGasPrice;        // 0.1 gwei (Arbitrum)
    uint256 maxSlippage;        // 100 = 1%
    uint256 maxDrawdown;        // 2000 = 20%
    uint256 volatilityWindow;   // 24 hours
    uint256 rebalanceThreshold; // 500 = 5%
}
```

## Installation

### Prerequisites

- Foundry (for compilation and testing)
- Node.js 18+ (optional, for scripts)
- Git

### Setup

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