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

# Install dependencies
npm install
```

## 🚀 Quick Start

### 1. Configure Environment

Create a `.env` file:

```env
ARBITRUM_RPC_URL=https://arb1.arbitrum.io/rpc
PRIVATE_KEY=your_private_key_here
ARBISCAN_API_KEY=your_arbiscan_api_key # Optional
```

### 2. Compile Contracts

```bash
npm run compile
```

### 3. Run Tests

```bash
npm test
```

### 4. Deploy to Arbitrum

```bash
npm run deploy
```

## 📖 Documentation

- [Detailed Usage Guide](USAGE.md) - Complete guide on deployment, configuration, and operation
- [Contract Architecture](#contract-architecture) - Technical details below

## 🏗️ Contract Architecture

### Main Contract: NFTLPHook

The core contract that manages liquidity positions:

```
NFTLPHook.sol
├── Auto-fee collection mechanism
│   ├── Time-based triggers
│   └── Value-based triggers
├── Fee tier optimization
│   ├── Volatility analysis
│   └── Dynamic tier selection
├── Volatility-based range adjustment
│   ├── Tight ranges (±2%) for low volatility
│   ├── Medium ranges (±5%) for normal volatility
│   └── Wide ranges (±10%) for high volatility
└── Guardrails
    ├── Gas price limits
    ├── Slippage protection
    └── Drawdown monitoring
```

### Supporting Components

**Interfaces** (`contracts/interfaces/`)
- `INonfungiblePositionManager.sol` - Uniswap V3 position management
- `IUniswapV3Pool.sol` - Pool interaction interface

**Libraries** (`contracts/libraries/`)
- `VolatilityOracle.sol` - Volatility calculation utilities
- `TickMath.sol` - Tick and range calculation helpers

## 🎯 Key Parameters

### Volatility Thresholds
- **Low Volatility**: < 5% → Uses 0.05% fee tier, ±2% range
- **Medium Volatility**: 5-20% → Uses 0.3% fee tier, ±5% range
- **High Volatility**: > 20% → Uses 1% fee tier, ±10% range

### Default Guardrails
- **Max Gas Price**: 5 gwei
- **Max Slippage**: 1% (100 basis points)
- **Max Drawdown**: 10% (1000 basis points)

### Fee Collection
- **Time Interval**: 1 day minimum
- **Minimum Threshold**: 0.001 ETH value in fees

## 📊 Usage Example

```javascript
const { ethers } = require("hardhat");

// Deploy contract
const NFTLPHook = await ethers.getContractFactory("NFTLPHook");
const hook = await NFTLPHook.deploy();

// Set initial volatility
await hook.updateVolatility(10); // 10% volatility

// Get optimal fee tier
const feeTier = await hook.optimizeFeeTier(); // Returns 3000 (0.3%)

// Calculate optimal range
const range = await hook.calculateOptimalRange(); // Returns 500 (±5%)

// Collect fees
await hook.collectFees();

// Monitor performance
const metrics = await hook.getPerformanceMetrics();
console.log("Total fees collected:", metrics.feesCollected);
console.log("Current drawdown:", metrics.drawdownBps / 100, "%");
```

## 🧪 Testing

The project includes comprehensive tests covering:

- ✅ Deployment and initialization
- ✅ Volatility management and updates
- ✅ Fee tier optimization logic
- ✅ Range calculation based on volatility
- ✅ Guardrail enforcement
- ✅ Position management
- ✅ Emergency stop procedures
- ✅ Access control

Run tests with coverage:

```bash
npm test
```

## 🔐 Security

### Implemented Protections
- Owner-only access for critical functions
- ReentrancyGuard on state-changing operations
- Input validation on all parameters
- Gas price checks before rebalancing
- Slippage limits on all trades
- Automatic drawdown monitoring

### Audit Status
⚠️ This contract has not been audited. Use at your own risk. Recommended for testnet use only until professionally audited.

## 🛣️ Roadmap

- [ ] Professional security audit
- [ ] Mainnet deployment
- [ ] Automated bot for hands-free operation
- [ ] Advanced volatility models (GARCH, implied volatility)
- [ ] Multi-pool support
- [ ] Cross-chain expansion
- [ ] Web dashboard for monitoring
- [ ] Mobile notifications for important events

## 🤝 Contributing

Contributions are welcome! Please follow these steps:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## ⚠️ Disclaimer

This software is provided "as is", without warranty of any kind. Liquidity provision involves risk of impermanent loss and smart contract risks. Always do your own research and never invest more than you can afford to lose.

## 📞 Support

For questions, issues, or contributions:
- Open an issue on GitHub
- Review the [Usage Guide](USAGE.md)

## 🙏 Acknowledgments

- Uniswap V3 for the innovative concentrated liquidity protocol
- Arbitrum for the efficient L2 infrastructure
- OpenZeppelin for secure contract libraries
- The DeFi community for continuous innovation